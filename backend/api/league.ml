open Db
module Phase = Engine.Phase

let phases =
  Phase.
    [
      Expansion_draft;
      Draft_lottery;
      Draft;
      Free_agency;
      Offseason;
      Regular_season;
      Play_in;
      Playoffs;
      Complete;
    ]
  |> List.map Phase.to_string

let kinds =
  [
    "TRADE_APPROVED";
    "TRADE_PENDING";
    "TRADE_REJECTED";
    "TRADE_REVERTED";
    "FREE_AGENT_SIGNED";
    "FREE_AGENT_LISTED";
    "FREE_AGENT_BID";
    "FREE_AGENT_CLOSED";
    "PLAYER_RELEASED";
    "DRAFT_SELECTION";
    "DRAFT_PICK_RESOLVED";
    "DRAFT_PICK_PASSED";
    "DRAFT_RESET";
    "EXPANSION_SELECTION";
    "ROSTER_EDIT";
    "CONTRACT_EDIT";
    "TACTICS_EDIT";
    "STAFF_EDIT";
    "SETTINGS_EDIT";
    "PHASE_CHANGE";
    "POSTSEASON_REVEAL";
    "SNAPSHOT_CREATED";
    "SIM_RUN";
    "INJURY_EDIT";
    "POPULARITY_EDIT";
    "DRAFT_LOTTERY";
    "ROLLBACK";
  ]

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

let string key row = Json.(get key row |> as_string)
let integer key row = Json.(get key row |> as_int)
let boolean key row = Json.(get key row |> as_bool)

let find_season db year =
  let+ row =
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
  | None when year = None ->
      Error.unavailable "The league database has not been seeded."
  | None -> Error.not_found "That season does not exist."
  | Some row ->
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

let team db abbr =
  one ~booleans:[ "isExpansion" ] db team_fields
    "SELECT * FROM Team WHERE abbreviation = ?"
    [ text abbr ]

let team_id db abbr =
  let+ result = team db abbr in
  integer "id" result

let player_id db slug =
  scalar_int db "SELECT id AS value FROM Player WHERE slug = ?" [ text slug ]

let take count xs = List.filteri (fun index _ -> index < count) xs

let page fields key limit offset rows =
  let visible = take limit rows in
  let next = if List.length rows > limit then Some (offset + limit) else None in
  Json.obj
    (fields
    @ [ (key, Json.list visible); ("nextOffset", Json.option Json.int next) ])

let caps db season =
  let+ rows =
    query db
      {sql|
        SELECT json_array(t.id, COUNT(r.playerId), COALESCE(SUM(c.salaryCost), 0))
        FROM Team t LEFT JOIN RosterSpot r ON t.id = r.teamId
        LEFT JOIN PlayerContract c ON r.playerId = c.playerId
          AND c.startSeasonYear <= ? AND (c.endSeasonYear IS NULL OR c.endSeasonYear >= ?)
        GROUP BY t.id
      |sql}
      [ int season.year; int season.year ]
  in
  List.map
    (function
      | `List [ `Int id; `Int count; `Int cost ] -> (id, (count, cost))
      | _ -> assert false)
    rows

let cap_json season (count, used) =
  Json.(
    obj
      [
        ("used", int used);
        ("limit", int season.salary_cap);
        ("room", int (season.salary_cap - used));
        ("rosterCount", int count);
        ("rosterMin", int season.roster_min);
        ("rosterMax", int season.roster_max);
      ])

let room season (count, used) ~salary ~abbr =
  if salary > season.max_salary then
    Error.conflict "The salary exceeds the individual maximum.";
  if count >= season.roster_max then
    Error.conflict ("The roster is full for " ^ abbr ^ ".");
  if used + salary > season.salary_cap then
    let over = used + salary - season.salary_cap in
    Error.conflict ~code:"CAP_EXCEEDED"
      ~details:Json.(obj [ ("team", string abbr); ("overBy", int over) ])
      (Printf.sprintf "%s would exceed its salary cap by %d." abbr over)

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
