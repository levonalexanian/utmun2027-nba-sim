open Db
module Phase = Engine.Phase

let phases = List.map Phase.to_string Phase.all
let kinds = List.map Engine.Audit_kind.to_string Engine.Audit_kind.all

type season = {
  id : int;
  year : int;
  phase : Phase.t;
  day : int;
  public_day : int;
  deadline : bool;
  popularity : int;
  salary_cap : int;
  max_salary : int;
  roster_min : int;
  roster_max : int;
}

let sentence text =
  if String.ends_with ~suffix:"." text then text else text ^ "."

let string key row = Json.(get key row |> as_string)
let integer key row = Json.(get key row |> as_int)
let boolean key row = Json.(get key row |> as_bool)

let find_season db year =
  let* row =
    maybe ~booleans:[ "tradeDeadlinePassed" ] db
      [
        "id";
        "startYear";
        "phase";
        "regularSeasonDay";
        "simDay";
        "tradeDeadlinePassed";
        "popularity";
        "salaryCap";
        "maxIndividualSalary";
        "rosterMin";
        "rosterMax";
      ]
      {sql|
        SELECT s.*, l.popularity, l.rosterMin, l.rosterMax,
          s.regularSeasonDay +
          COALESCE((SELECT MAX(g.day) FROM Game g WHERE g.seasonId=s.id AND g.stage='PLAY_IN'
                      AND g.revealedAt IS NOT NULL),0) +
          COALESCE((SELECT MAX(g.day) FROM Game g WHERE g.seasonId=s.id AND g.stage='PLAYOFFS'
                      AND g.revealedAt IS NOT NULL),0) AS simDay
        FROM LeagueSettings l
        JOIN SimSeason s ON (CASE WHEN ? IS NULL THEN s.id = l.currentSeasonId ELSE s.startYear = ? END)
        WHERE l.id = 1
      |sql}
      [ option int year; option int year ]
  in
  match row with
  | None ->
      let+ ready =
        scalar_int db
          "SELECT EXISTS(SELECT 1 FROM LeagueSettings l JOIN SimSeason s ON \
           s.id=l.currentSeasonId WHERE l.id=1) AS value"
          []
      in
      if ready = 0 then
        Error.unavailable "The league database has not been seeded."
      else Error.not_found "That season does not exist."
  | Some row ->
      Lwt.return
        {
          id = integer "id" row;
          year = integer "startYear" row;
          phase = string "phase" row |> Phase.of_string |> Option.get;
          day = integer "regularSeasonDay" row;
          public_day = integer "simDay" row;
          deadline = boolean "tradeDeadlinePassed" row;
          popularity = integer "popularity" row;
          salary_cap = integer "salaryCap" row;
          max_salary = integer "maxIndividualSalary" row;
          roster_min = integer "rosterMin" row;
          roster_max = integer "rosterMax" row;
        }

let current db = find_season db None

let status season =
  Json.(
    obj
      [
        ("seasonYear", int season.year);
        ("phase", string (Phase.to_string season.phase));
        ("simDay", int season.public_day);
        ("popularity", int season.popularity);
        ("tradeDeadlinePassed", bool season.deadline);
      ])

let settings season =
  Json.(
    obj
      [
        ("seasonYear", int season.year);
        ("salaryCap", int season.salary_cap);
        ("maxIndividualSalary", int season.max_salary);
        ("rosterMin", int season.roster_min);
        ("rosterMax", int season.roster_max);
      ])

let demand_phase season allowed =
  if not (List.mem season.phase allowed) then
    Error.conflict ~code:"INVALID_PHASE"
      ("This action is unavailable in " ^ Phase.to_string season.phase ^ ".")

let team_fields =
  [
    "id";
    "abbreviation";
    "name";
    "conference";
    "division";
    "gmName";
    "isExpansion";
  ]

let team_directory db =
  let+ rows = query db "SELECT json_array(abbreviation,id) FROM Team" [] in
  List.map
    (function
      | `List [ `String abbr; `Int id ] -> (abbr, id) | _ -> assert false)
    rows

let team db abbr =
  let+ teams =
    rows ~booleans:[ "isExpansion" ] db team_fields
      "SELECT * FROM Team WHERE abbreviation=?"
      [ text abbr ]
  in
  resource ("Unknown team " ^ abbr ^ ".") teams

let team_id db abbr =
  let+ found =
    maybe db [ "id" ] "SELECT id FROM Team WHERE abbreviation=?" [ text abbr ]
  in
  match found with
  | None -> Error.not_found ("Unknown team " ^ abbr ^ ".")
  | Some row -> integer "id" row

let player_id db slug =
  let+ found =
    maybe db [ "id" ] "SELECT id FROM Player WHERE slug=?" [ text slug ]
  in
  match found with
  | None -> Error.not_found "That player does not exist."
  | Some row -> integer "id" row

let page_slice limit offset rows =
  if List.length rows > limit then (List.take limit rows, Some (offset + limit))
  else (rows, None)

let page fields key limit offset rows =
  let visible, next = page_slice limit offset rows in
  Json.obj
    (fields
    @ [ (key, Json.list visible); ("nextOffset", Json.option Json.int next) ])

let payroll_sql =
  {sql|
    SELECT t.id AS teamId, COUNT(r.playerId) AS rosterCount, COALESCE(SUM(c.salaryCost), 0) AS spent
    FROM Team t LEFT JOIN RosterSpot r ON t.id = r.teamId
    LEFT JOIN PlayerContract c ON r.playerId = c.playerId
      AND
  |sql}
  ^ Engine.Contract.effective ~contract:"c" ~year:"?"
  ^ {sql|
    WHERE t.id = COALESCE(?, t.id) GROUP BY t.id
  |sql}

let caps ?team db season =
  let+ rows =
    query db
      ("SELECT json_array(teamId,rosterCount,spent) FROM (" ^ payroll_sql ^ ")")
      [ int season.year; int season.year; option int team ]
  in
  List.map
    (function
      | `List [ `Int id; `Int count; `Int cost ] -> (id, (count, cost))
      | _ -> assert false)
    rows

let active_salary season = function
  | Some row
    when Engine.Contract.active ~year:season.year
           ~start_year:(integer "startSeasonYear" row)
           ~end_year:
             (match Json.get "endSeasonYear" row with
             | `Int year -> Some year
             | _ -> None) ->
      Some (integer "salaryCost" row)
  | _ -> None

let minimum_lineup = Engine.Game.lineup_size
let max_starters = minimum_lineup
let regulation_minutes = Engine.Game.regulation_minutes
let max_rotation_minutes = regulation_minutes * max_starters

let healthy_roster db season team =
  query db
    ({sql|
      SELECT json_quote(r.playerId) FROM RosterSpot r
      JOIN PlayerContract c ON c.playerId=r.playerId AND
    |sql}
    ^ Engine.Contract.effective ~contract:"c" ~year:"?"
    ^ {sql|
      WHERE r.teamId=? AND NOT EXISTS (
        SELECT 1 FROM Injury i WHERE i.seasonId=? AND i.playerId=r.playerId AND i.gamesRemaining>0)
    |sql}
    )
    [ int season.year; int season.year; int team; int season.id ]
  |> Lwt.map (List.map Json.as_int)

let playable season = Option.is_some (Phase.stage season.phase)

let worsens_lineup season ~before ~after =
  playable season && after < minimum_lineup && after < before

let roster_moves = Phase.[ Offseason; Free_agency; Draft; Regular_season ]

let demand_roster_move season =
  demand_phase season roster_moves;
  if season.phase = Phase.Regular_season && season.deadline then
    Error.conflict "The regular-season roster deadline has passed."

let check_source body team =
  if Input.require "fromTeam" Input.team_field body <> team then
    Error.conflict
      ~details:Json.(obj [ ("field", string "fromTeam") ])
      "The player is no longer on the specified source roster."

let require_source_minimum ~allow_offseason_departure season count team =
  if
    ((not allow_offseason_departure) || playable season)
    && count <= season.roster_min
  then Error.conflict (team ^ " would fall below the roster minimum.")

let ensure_lineup_after_departure db season ~team ~abbr ~player =
  if not (playable season) then Lwt.return_unit
  else
    let+ healthy = healthy_roster db season team in
    let before = List.length healthy in
    let after = before - Bool.to_int (List.mem player healthy) in
    if worsens_lineup season ~before ~after then
      Error.conflict ~code:"LINEUP_UNAVAILABLE"
        (abbr
       ^ " would have fewer than five healthy players with active contracts.")

let cap_json season (count, used) =
  Json.(
    obj
      [
        ("used", int used);
        ("limit", int season.salary_cap);
        ("maxIndividualSalary", int season.max_salary);
        ("maxStarters", int max_starters);
        ("regulationMinutes", int regulation_minutes);
        ("room", int (season.salary_cap - used));
        ("rosterCount", int count);
        ("rosterMin", int season.roster_min);
        ("rosterMax", int season.roster_max);
      ])

type capacity_issue = Individual | Full | Cap of int

let capacity season (count, used) ~salary =
  if salary > season.max_salary then Some Individual
  else if count >= season.roster_max then Some Full
  else if used + salary > season.salary_cap then
    Some (Cap (used + salary - season.salary_cap))
  else None

let reject_capacity ~abbr = function
  | Individual -> Error.conflict "The salary exceeds the individual maximum."
  | Full -> Error.conflict ("The roster is full for " ^ abbr ^ ".")
  | Cap over ->
      Error.conflict ~code:"CAP_EXCEEDED"
        ~details:Json.(obj [ ("team", string abbr); ("overBy", int over) ])
        (Printf.sprintf "%s would exceed its salary cap by %d." abbr over)

let room season payroll ~salary ~abbr =
  Option.iter (reject_capacity ~abbr) (capacity season payroll ~salary)

let ensure_draft_salary season salary =
  if salary > season.max_salary then
    Error.conflict "The rookie salary exceeds the individual maximum."

let add_roster db ~team ~player =
  exec db "INSERT INTO RosterSpot(teamId, playerId) VALUES (?, ?)"
    [ int team; int player ]

let move_roster db ~team ~player =
  exec db
    "UPDATE RosterSpot SET teamId = ?, rotationOrder = NULL, isStarter = 0, \
     targetMinutes = NULL WHERE playerId = ?"
    [ int team; int player ]

let add_contract db season ~player ~salary =
  exec db
    "INSERT INTO PlayerContract(playerId, status, salaryCost, startSeasonYear) \
     VALUES (?, 'ACTIVE', ?, ?)"
    [ int player; int salary; int season.year ]

let roster_spot db player =
  maybe ~booleans:[ "isStarter" ] db
    [ "teamId"; "rotationOrder"; "targetMinutes"; "isStarter" ]
    "SELECT * FROM RosterSpot WHERE playerId=?"
    [ int player ]

let nullable_int = function `Int value -> int value | _ -> Null

let restore_roster db season ~player ~from_team ~to_team spot =
  let order = Json.get "rotationOrder" spot in
  (match order with
  | `Int slot when slot < 1 || slot > season.roster_max ->
      Error.conflict ~code:"ROTATION_LIMIT"
        "The original rotation slot is outside the current roster limit."
  | _ -> ());
  let order = nullable_int order in
  let* occupied =
    scalar_int db
      "SELECT EXISTS(SELECT 1 FROM RosterSpot WHERE teamId=? AND \
       rotationOrder=? AND playerId<>?) AS value"
      [ int to_team; order; int player ]
  in
  if occupied <> 0 then
    Error.conflict ~code:"ROTATION_SLOT_OCCUPIED"
      "The original rotation slot is occupied.";
  let starter = Json.get "isStarter" spot = Json.bool true in
  let minutes = Json.get "targetMinutes" spot in
  let* rotation =
    one db [ "starters"; "minutes" ]
      {sql|SELECT COALESCE(SUM(isStarter),0) AS starters,
        COALESCE(SUM(targetMinutes),0) AS minutes FROM RosterSpot WHERE teamId=? AND playerId<>?|sql}
      [ int to_team; int player ]
  in
  let assigned = match minutes with `Int value -> value | _ -> 0 in
  if
    integer "starters" rotation + Bool.to_int starter > max_starters
    || integer "minutes" rotation + assigned > max_rotation_minutes
  then
    Error.conflict ~code:"ROTATION_LIMIT"
      (Printf.sprintf
         "The original rotation would exceed %d starters or %d assigned \
          minutes."
         max_starters max_rotation_minutes);
  let+ moved =
    returning_int db
      "UPDATE RosterSpot SET \
       teamId=?,rotationOrder=?,targetMinutes=?,isStarter=?\n\
      \       WHERE playerId=? AND teamId=? RETURNING playerId"
      [
        int to_team;
        order;
        nullable_int minutes;
        bool starter;
        int player;
        int from_team;
      ]
  in
  if moved <> Some player then
    Error.conflict ~code:"ROSTER_CHANGED"
      "The player is no longer on the expected roster."
