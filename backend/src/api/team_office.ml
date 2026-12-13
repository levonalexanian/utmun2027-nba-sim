open Db
open Engine.Phase
module Players = Map.Make (String)

let check_expected body current =
  if
    Json.has "expected" body
    && not (Yojson.Safe.equal (Json.get "expected" body) current)
  then
    Error.conflict
      "This team changed. Refresh and review your edits before saving."

let rotation db season req body =
  League.demand_phase season (League.roster_moves @ [ Play_in; Playoffs ]);
  let body =
    Input.object_ ~allow_actor:true [ "players"; "expected" ] "body" body
  in
  let team = Input.param_team req in
  let* team_id = League.team_id db team in
  let* before = Catalog.roster db team_id in
  let decode name row =
    let row =
      Input.object_
        [ "playerSlug"; "rotationOrder"; "isStarter"; "targetMinutes" ]
        name row
    in
    let slug = Input.require ~at:name "playerSlug" Input.slug_field row in
    let order =
      Input.optional ~at:name "rotationOrder"
        (Input.int_field ?min:None ~max:season.League.roster_max)
        row
    in
    let starter = Input.require ~at:name "isStarter" Input.a_bool row in
    let minutes =
      Input.optional ~at:name "targetMinutes"
        (Input.int_field ~min:0 ~max:League.regulation_minutes)
        row
    in
    (slug, order, starter, minutes)
  in
  let requested =
    Input.require "players"
      (Input.an_array ~max:(List.length before) decode)
      body
  in
  let slugs =
    List.map (fun (slug, _, _, _) -> slug) requested |> Input.unique "players"
  in
  let slots = Hashtbl.create (List.length requested) in
  List.iteri
    (fun index (_, order, _, _) ->
      Option.iter
        (fun slot ->
          if Hashtbl.mem slots slot then
            Error.invalid
              ~field:(Printf.sprintf "players[%d].rotationOrder" index)
              "A rotation slot can be assigned only once.";
          Hashtbl.add slots slot ())
        order)
    requested;
  if
    List.length (List.filter (fun (_, _, starter, _) -> starter) requested)
    > League.max_starters
  then
    Error.invalid
      (Printf.sprintf "The rotation can have at most %d starters."
         League.max_starters);
  let target =
    List.fold_left
      (fun total (_, _, _, minutes) -> total + Option.value ~default:0 minutes)
      0 requested
  in
  if target > League.max_rotation_minutes then
    Error.invalid
      (Printf.sprintf
         "The rotation can assign at most %d total regulation minutes."
         League.max_rotation_minutes);
  let players =
    List.map
      (fun row -> (League.string "slug" row, League.integer "id" row))
      before
    |> List.to_seq |> Players.of_seq
  in
  if List.exists (fun slug -> not (Players.mem slug players)) slugs then
    Error.invalid ~field:"players"
      "A submitted player is absent from this roster.";
  if Players.cardinal players <> List.length slugs then
    Error.conflict "Send the complete current roster when editing the rotation.";
  check_expected body
    (Json.list
       (List.map
          (fun row ->
            Json.obj
              (List.map
                 (fun key -> (key, Json.get key row))
                 [ "slug"; "rotationOrder"; "isStarter"; "targetMinutes" ]))
          before));
  let assignments =
    List.map
      (fun (slug, order, starter, minutes) ->
        Json.(
          list
            [
              int (Players.find slug players);
              option int order;
              bool starter;
              option int minutes;
            ]))
      requested
  in
  let* () =
    exec db "UPDATE RosterSpot SET rotationOrder = NULL WHERE teamId = ?"
      [ int team_id ]
  in
  let* () =
    exec db
      {sql|UPDATE RosterSpot SET rotationOrder=json_extract(value,'$[1]'),
        isStarter=json_extract(value,'$[2]'),targetMinutes=json_extract(value,'$[3]')
        FROM json_each(?) WHERE teamId=? AND playerId=json_extract(value,'$[0]')|sql}
      [ text Json.(to_string (list assignments)); int team_id ]
  in
  let+ after = Catalog.roster db team_id in
  if before = after then Error.conflict "The rotation is unchanged.";
  let result = Json.list after in
  Office.change ~kind:Roster_edit ~teams:[ team_id ]
    ~summary:("Updated the " ^ team ^ " rotation.")
    ~before:(Json.list before) ~after:result result

let contract db season req body =
  League.demand_phase season League.roster_moves;
  let body =
    Input.object_ ~allow_actor:true
      [ "salaryCost"; "status"; "endSeasonYear"; "reason"; "fromTeam" ]
      "body" body
  in
  if
    not
      (List.exists
         (fun key -> Json.has key body)
         [ "salaryCost"; "status"; "endSeasonYear" ])
  then Error.invalid "Supply at least one contract term.";
  let slug = Input.param_slug req in
  let reason = Input.require "reason" Input.note body in
  let* card = Catalog.player db slug in
  let player_id = League.integer "id" card in
  let team =
    match Json.get "team" card with
    | `String team -> team
    | _ -> Error.conflict "This player is not on a roster."
  in
  League.check_source body team;
  let* team_id = League.team_id db team in
  let* contract = Catalog.contract db player_id in
  let before = Option.value contract ~default:Json.null in
  let start_year =
    Option.fold ~none:season.year
      ~some:(League.integer "startSeasonYear")
      contract
  in
  let salary =
    Input.patch_value "salaryCost" Input.positive_int_field body
      (Option.fold
         ~none:(League.integer "openingSalaryCost" card)
         ~some:(League.integer "salaryCost")
         contract)
  in
  let status =
    Input.patch_value "status"
      (Input.enum_field [ "ACTIVE"; "EXPIRING" ])
      body
      (if before = Json.null then "ACTIVE" else League.string "status" before)
  in
  let end_year =
    match
      Input.patch "endSeasonYear"
        (Input.int_field ~min:(max season.year start_year) ~max:9999)
        body
    with
    | Null -> None
    | Value year -> Some year
    | Absent -> (
        match Json.get "endSeasonYear" before with
        | `Int year -> Some year
        | _ -> None)
  in
  if status = "EXPIRING" && end_year = None then
    Error.invalid ~field:"endSeasonYear"
      "Expiring contracts require an end season.";
  let* caps = League.caps ~team:team_id db season in
  let _, used = List.assoc team_id caps in
  let active_salary = League.active_salary season contract in
  let proposed =
    Json.obj
      [
        ("status", Json.string status);
        ("salaryCost", Json.int salary);
        ("startSeasonYear", Json.int start_year);
        ("endSeasonYear", Json.option Json.int end_year);
      ]
  in
  if before = proposed then Error.conflict "The contract is unchanged.";
  let new_salary = League.active_salary season (Some proposed) in
  let new_total =
    used
    - Option.value ~default:0 active_salary
    + Option.value ~default:0 new_salary
  in
  if new_total > season.salary_cap && new_total > used then
    Error.conflict ~code:"CAP_EXCEEDED"
      ("The contract would exceed " ^ team ^ "'s cap.");
  let previous_salary =
    Option.fold ~none:0 ~some:(League.integer "salaryCost") contract
  in
  let extended =
    match (Json.get "endSeasonYear" before, end_year) with
    | `Int old, Some year -> year > old
    | `Int _, None -> true
    | _ -> false
  in
  if salary > season.max_salary && (salary > previous_salary || extended) then
    Error.conflict "The salary exceeds the individual maximum.";
  let* () =
    exec db
      {sql|
        INSERT INTO PlayerContract(playerId,status,salaryCost,startSeasonYear,endSeasonYear)
        VALUES (?,?,?,?,?) ON CONFLICT(playerId) DO UPDATE SET status=excluded.status,
          salaryCost=excluded.salaryCost, endSeasonYear=excluded.endSeasonYear
      |sql}
      [
        int player_id;
        text status;
        int salary;
        int start_year;
        option int end_year;
      ]
  in
  let+ after = Catalog.contract db player_id in
  let result = Option.get after in
  Office.change ~kind:Contract_edit ~player:player_id ~teams:[ team_id ]
    ~summary:
      (Printf.sprintf "Amended %s’s contract with %s. %s"
         (League.string "name" card)
         team reason)
    ~before ~after:result result

let tactics db _season req body =
  let body =
    Input.object_ ~allow_actor:true
      ("expected" :: Catalog.tactics_fields)
      "body" body
  in
  let abbr = Input.param_team req in
  let pace = Input.require "pace" (Input.int_field ~min:(-2) ~max:2) body in
  let threes =
    Input.require "threePointEmphasis" (Input.int_field ~min:(-2) ~max:2) body
  in
  let defense =
    Input.require "defensiveFocus"
      (Input.enum_field [ "BALANCED"; "PERIMETER"; "INTERIOR" ])
      body
  in
  let load =
    Input.require "loadManagement" (Input.int_field ~min:0 ~max:2) body
  in
  let development =
    Input.require "developmentPlan"
      (Input.enum_field
         [ "BALANCED"; "SHOOTING"; "PLAYMAKING"; "DEFENSE"; "REBOUNDING" ])
      body
  in
  let notes = Input.optional "notes" Input.note body in
  let* team = League.team_id db abbr in
  let* before = Catalog.tactics db team in
  check_expected body (Option.value ~default:Json.null before);
  let* () =
    exec db
      {sql|
        INSERT INTO TeamTactics(teamId,pace,threePointEmphasis,defensiveFocus,loadManagement,developmentPlan,notes)
        VALUES(?,?,?,?,?,?,?) ON CONFLICT(teamId) DO UPDATE SET pace=excluded.pace,
          threePointEmphasis=excluded.threePointEmphasis,defensiveFocus=excluded.defensiveFocus,
          loadManagement=excluded.loadManagement, developmentPlan=excluded.developmentPlan,notes=excluded.notes
      |sql}
      [
        int team;
        int pace;
        int threes;
        text defense;
        int load;
        text development;
        option text notes;
      ]
  in
  let+ after = Catalog.tactics db team in
  if before = after then Error.conflict "The tactics assignment is unchanged.";
  let result = Option.get after in
  Office.change ?before ~after:result ~kind:Tactics_edit ~teams:[ team ]
    ~summary:("Updated " ^ abbr ^ " tactics.")
    result

let staff db _season req body =
  let body =
    Input.object_ ~allow_actor:true
      [ "name"; "quality"; "plan"; "expected" ]
      "body" body
  in
  let abbr = Input.param_team req in
  let role =
    Input.choice "role"
      [ "HEAD_COACH"; "DEVELOPMENT"; "NUTRITION" ]
      (Dream.param req "role")
  in
  let name = Input.optional "name" (Input.string_field ~max:100) body in
  let quality = Input.require "quality" (Input.int_field ~min:0 ~max:10) body in
  let plan = Input.optional "plan" Input.note body in
  let* team = League.team_id db abbr in
  let get () =
    maybe db Catalog.staff_fields
      "SELECT * FROM TeamStaff WHERE teamId = ? AND role = ?"
      [ int team; text role ]
  in
  let* before = get () in
  check_expected body (Option.value ~default:Json.null before);
  let* () =
    exec db
      {sql|
        INSERT INTO TeamStaff(teamId,role,name,quality,plan) VALUES(?,?,?,?,?)
        ON CONFLICT(teamId,role) DO UPDATE SET name=excluded.name,quality=excluded.quality,plan=excluded.plan
      |sql}
      [ int team; text role; option text name; int quality; option text plan ]
  in
  let+ after = get () in
  if before = after then Error.conflict "The staff assignment is unchanged.";
  let result = Option.get after in
  Office.change ?before ~after:result ~kind:Staff_edit ~teams:[ team ]
    ~summary:
      ("Updated " ^ abbr ^ " "
      ^ (String.lowercase_ascii role
        |> String.map (function '_' -> ' ' | c -> c))
      ^ ".")
    result

let settings_values season body =
  let keys = [ "salaryCap"; "maxIndividualSalary"; "rosterMin"; "rosterMax" ] in
  let body =
    Input.object_ ~allow_actor:true
      ("expectedSeasonYear" :: "expectedSettings" :: "reason" :: "confirmation"
     :: keys)
      "body" body
  in
  let reason = Input.require "reason" Input.note body in
  let current = League.settings season in
  if
    Input.require "expectedSeasonYear" Input.positive_int_field body
    <> season.year
  then
    Error.conflict ~code:"STALE_SETTINGS"
      "The active season changed. Review the new season limits.";
  (match Input.patch "expectedSettings" (Input.object_ keys) body with
  | Input.Absent -> ()
  | Input.Null -> Error.invalid "Expected settings must be an object."
  | Input.Value expected ->
      List.iter
        (fun (key, value) ->
          if Input.int_field key value <> League.integer key current then
            Error.conflict ~code:"STALE_SETTINGS"
              "League limits changed. Review the current values.")
        (Json.fields expected));
  if not (List.exists (fun key -> Json.has key body) keys) then
    Error.invalid "Supply at least one setting.";
  if Json.has "salaryCap" body || Json.has "maxIndividualSalary" body then
    Input.confirmation "CAPS" body;
  let new_value key min max initial =
    Input.patch_value key (Input.int_field ~min ~max) body initial
  in
  let cap = new_value "salaryCap" 1 1000 season.League.salary_cap in
  let max_salary = new_value "maxIndividualSalary" 1 cap season.max_salary in
  let roster_min = new_value "rosterMin" 5 100 season.roster_min in
  let roster_max = new_value "rosterMax" 5 100 season.roster_max in
  if max_salary > cap then
    Error.invalid "The individual salary maximum must fit within the cap.";
  if roster_min > roster_max then
    Error.invalid "Roster minimum cannot exceed roster maximum.";
  if
    (cap, max_salary, roster_min, roster_max)
    = ( season.salary_cap,
        season.max_salary,
        season.roster_min,
        season.roster_max )
  then Error.conflict "League settings already have those values.";
  (reason, cap, max_salary, roster_min, roster_max)

let settings db season _req body =
  let reason, cap, max_salary, roster_min, roster_max =
    settings_values season body
  in
  let* () =
    if season.League.phase = Expansion_draft then
      Expansion.ensure_feasible db
        { season with salary_cap = cap; max_salary; roster_max }
    else Lwt.return_unit
  in
  if cap < roster_min then
    Error.invalid
      ~field:(if Json.has "salaryCap" body then "salaryCap" else "rosterMin")
      "The cap must cover at least one salary unit per required roster spot.";
  let* () =
    if roster_max >= season.League.roster_max then Lwt.return_unit
    else
      let+ invalid =
        scalar_int db
          "SELECT EXISTS(SELECT 1 FROM RosterSpot WHERE rotationOrder>?) AS \
           value"
          [ int roster_max ]
      in
      if invalid <> 0 then
        Error.conflict ~code:"ROTATION_LIMIT"
          "Move existing rotation slots within the new roster maximum first."
  in
  let* () =
    exec db
      "UPDATE SimSeason SET salaryCap = ?, maxIndividualSalary = ? WHERE id = ?"
      [ int cap; int max_salary; int season.id ]
  in
  let* () =
    exec db
      "UPDATE LeagueSettings SET rosterMin = ?, rosterMax = ? WHERE id = 1"
      [ int roster_min; int roster_max ]
  in
  let+ updated = League.current db in
  let result = League.settings updated in
  Office.change ~kind:Settings_edit ~public:true ~summary:reason
    ~before:(League.settings season) ~after:result result

let popularity db season _req body =
  let body =
    Input.object_ ~allow_actor:true [ "value"; "reason" ] "body" body
  in
  let value = Input.require "value" (Input.int_field ~min:0 ~max:100) body in
  let reason = Input.require "reason" Input.note body in
  if value = season.League.popularity then
    Error.conflict "Popularity is already at that value.";
  let* () =
    exec db "UPDATE LeagueSettings SET popularity = ? WHERE id = 1"
      [ int value ]
  in
  let* () =
    exec db
      ("INSERT INTO \
        PopularityLog(seasonId,previousValue,newValue,reason,createdAt) VALUES \
        (?,?,?,?," ^ now ^ ")")
      [ int season.id; int season.popularity; int value; text reason ]
  in
  let* id = id db in
  let+ rows = Feed.popularity_log db "p.id = ?" [ int id ] in
  let result = exactly_one "Read saved popularity change" rows in
  Office.change ~kind:Popularity_edit ~public:true ~summary:reason
    ~before:(Json.int season.popularity)
    ~after:result result

let move_player db season req body =
  League.demand_roster_move season;
  let body =
    Input.object_ ~allow_actor:true
      [ "playerSlug"; "fromTeam"; "reason" ]
      "body" body
  in
  let from_team = Input.require "fromTeam" Input.team_field body in
  let to_team = Input.param_team req in
  if from_team = to_team then
    Error.invalid ~field:"fromTeam" "Choose a different destination team.";
  let slug = Input.require "playerSlug" Input.slug_field body in
  let reason = Input.require "reason" Input.note body in
  let* source =
    Error.body_reference "fromTeam" (fun () -> League.team_id db from_team)
  in
  let* before =
    Error.body_reference "playerSlug" (fun () -> Catalog.player db slug)
  in
  if Json.get "team" before <> Json.string from_team then
    Error.conflict
      ~details:Json.(obj [ ("field", string "fromTeam") ])
      "The player is no longer on the specified source roster.";
  let player = League.integer "id" before in
  let* contract = Catalog.contract db player in
  let salary =
    match League.active_salary season contract with
    | Some salary -> salary
    | None -> Error.conflict "A roster correction requires an active contract."
  in
  let* destination = League.team_id db to_team in
  let* caps = League.caps db season in
  let count, _ = List.assoc source caps in
  League.require_source_minimum ~allow_offseason_departure:false season count
    from_team;
  League.room season (List.assoc destination caps) ~salary ~abbr:to_team;
  let* () =
    League.ensure_lineup_after_departure db season ~team:source ~abbr:from_team
      ~player
  in
  let* spot = League.roster_spot db player in
  let* () = League.move_roster db ~team:destination ~player in
  let* after = Catalog.player db slug in
  let+ roster = Catalog.roster db destination in
  let before = Json.extend before [ ("rosterSpot", Option.get spot) ] in
  let moved = List.find (fun row -> League.integer "id" row = player) roster in
  let after =
    Json.extend after
      [
        ( "rosterSpot",
          Json.obj
            (("teamId", Json.int destination)
            :: List.map
                 (fun key -> (key, Json.get key moved))
                 [ "rotationOrder"; "targetMinutes"; "isStarter" ]) );
      ]
  in
  let summary =
    Printf.sprintf "%s moved from %s to %s. %s"
      (League.string "name" before)
      from_team to_team reason
  in
  Office.change ~kind:Roster_edit ~public:true ~teams:[ source; destination ]
    ~player ~summary ~before ~after (Json.list roster)
