open Db
open Engine.Phase

let admin db season = Catalog.draft ~admin:true db (Some season.League.year)
let ensure_draft season = League.demand_phase season [ Draft ]

let set_positions db year positions =
  let* () =
    exec db "UPDATE DraftPick SET pickNumber=NULL WHERE draftYear=?"
      [ int year ]
  in
  Lwt_list.iter_s
    (fun (pick, position) ->
      exec db "UPDATE DraftPick SET pickNumber=? WHERE id=?"
        [ int position; int pick ])
    positions

let completed_picks db season =
  rows ~json:[ "before"; "after" ] db
    [ "id"; "kind"; "playerId"; "ownerTeamId"; "auditId"; "before"; "after" ]
    {sql|
      SELECT d.id, a.kind, a.playerId, d.ownerTeamId, a.id AS auditId, a."before", a."after"
      FROM DraftPick d
      JOIN LeagueTransaction a ON a.id=(
        SELECT candidate.id FROM LeagueTransaction candidate WHERE candidate.draftPickId=d.id
          AND ((d.status='USED' AND candidate.kind='DRAFT_SELECTION')
            OR (d.status='FORFEITED' AND candidate.kind='DRAFT_PICK_PASSED')
            OR (d.status IN ('AVAILABLE','FORFEITED') AND candidate.kind='DRAFT_PICK_RESOLVED'))
          AND candidate.isPublic=1 AND candidate.rolledBackById IS NULL AND candidate.revertsId IS NULL
          AND NOT EXISTS (SELECT 1 FROM LeagueTransaction undo WHERE undo.revertsId=candidate.id AND undo.rolledBackById IS NULL)
        ORDER BY candidate.id DESC LIMIT 1)
      WHERE d.draftYear=? ORDER BY a.id DESC
    |sql}
    [ int season.League.year ]

let initial_order db season _req body =
  ensure_draft season;
  if season.League.year <> 2026 then
    Error.conflict "Only the 2026 draft uses manual expansion slots.";
  let body = Input.object_ ~allow_actor:true [ "expansionPicks" ] "body" body in
  let decode name item =
    let item = Input.object_ [ "team"; "round"; "pickNumber" ] name item in
    let team = Input.require "team" (Input.enum_field [ "SEA"; "LVJ" ]) item in
    let round = Input.require "round" (Input.int_field ~max:2) item in
    let pick = Input.require "pickNumber" (Input.int_field ~max:64) item in
    if ((pick - 1) / 32) + 1 <> round then
      Error.invalid "An expansion pick must be assigned within its round.";
    ((team, round), pick)
  in
  let expansion =
    Input.require "expansionPicks" (Input.an_array ~max:4 decode) body
  in
  let teams =
    List.map fst expansion |> Input.unique "Expansion team/round pairs"
  in
  let positions =
    List.map snd expansion |> Input.unique "Expansion pick numbers"
  in
  if List.length teams <> 4 then
    Error.invalid "Assign both rounds for Seattle and Las Vegas.";
  let* before = admin db season in
  let picks = Json.get "picks" before |> Json.as_list in
  if List.length picks <> 64 then
    Error.conflict "The 2026 draft is missing seeded pick assets.";
  let* actions = completed_picks db season in
  if
    List.exists
      (fun row -> League.string "kind" row <> "DRAFT_PICK_RESOLVED")
      actions
    || List.exists (fun pick -> League.string "status" pick = "USED") picks
  then Error.conflict "The order cannot be edited after a pick has been used.";
  let round_order round =
    let picks =
      List.filter (fun pick -> League.integer "round" pick = round) picks
    in
    let new_teams, existing =
      List.partition
        (fun pick ->
          List.mem (League.string "originalTeam" pick) [ "SEA"; "LVJ" ])
        picks
    in
    let slots = List.init 32 (fun i -> ((round - 1) * 32) + i + 1) in
    let existing_slots =
      List.filter (fun slot -> not (List.mem slot positions)) slots
    in
    let legacy_number pick =
      match Json.get "originalPickNumber" pick with
      | `Int i -> i
      | _ -> Error.conflict "A legacy pick has no published position."
    in
    List.map
      (fun pick ->
        ( League.integer "id" pick,
          List.assoc (League.string "originalTeam" pick, round) expansion ))
      new_teams
    @ List.map2
        (fun pick position -> (League.integer "id" pick, position))
        (List.sort
           (fun a b -> compare (legacy_number a) (legacy_number b))
           existing)
        existing_slots
  in
  let* () = set_positions db season.year (round_order 1 @ round_order 2) in
  let+ after = admin db season in
  Office.change ~kind:"DRAFT_PICK_RESOLVED"
    ~summary:"Set Seattle and Las Vegas draft slots."
    ~before:(Json.get "picks" before) ~after:(Json.get "picks" after) after

let assign_lottery_positions db season =
  let* previous = League.find_season db (Some (season.League.year - 1)) in
  let* standings = Engine_backend.standings db ~season_id:previous.id in
  let order =
    List.map (fun (row : Engine.Standings.standing) -> row.team.id) standings
  in
  let* lottery =
    query db
      "SELECT json_quote(teamId) FROM SeasonTeam WHERE seasonId=? AND \
       lotteryOrder IS NOT NULL ORDER BY lotteryOrder"
      [ int season.id ]
  in
  let lottery = List.map Json.as_int lottery in
  let worst_first = List.rev order in
  let first =
    lottery @ List.filter (fun team -> not (List.mem team lottery)) worst_first
  in
  let* picks =
    rows db
      [ "id"; "round"; "originalTeamId" ]
      "SELECT * FROM DraftPick WHERE draftYear=?"
      [ int season.year ]
  in
  if
    List.length picks <> 64
    || List.length first <> 32
    || List.length lottery <> 16
  then
    Error.conflict
      "The draft is missing seeded pick assets or prior-season standings.";
  let order =
    List.mapi (fun i team -> ((1, team), i + 1)) first
    @ List.mapi (fun i team -> ((2, team), i + 33)) worst_first
  in
  let positions =
    List.map
      (fun pick ->
        let key =
          (League.integer "round" pick, League.integer "originalTeamId" pick)
        in
        (League.integer "id" pick, List.assoc key order))
      picks
  in
  set_positions db season.year positions

let run_lottery db season _req body =
  League.demand_phase season [ Draft_lottery ];
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* before = admin db season in
  if League.boolean "ran" (Json.get "lottery" before) then
    Error.conflict "The lottery has already run.";
  let* () = Engine_backend.lottery db ~season_id:season.id in
  let* () = assign_lottery_positions db season in
  let+ after = admin db season in
  Office.change ~kind:"DRAFT_LOTTERY" ~summary:"Ran the draft lottery."
    ~before:(Json.get "lottery" before)
    ~after:(Json.get "lottery" after) after

let reveal_lottery db season _req body =
  League.demand_phase season [ Draft_lottery ];
  let body = Input.object_ ~allow_actor:true [ "count" ] "body" body in
  let count =
    Input.optional "count" (Input.int_field ~max:16) body |> Input.default 1
  in
  let* before = admin db season in
  let lottery = Json.get "lottery" before in
  if not (League.boolean "ran" lottery) then
    Error.conflict "Run the lottery before revealing slots.";
  let next = League.integer "revealedCount" lottery + count in
  if next > League.integer "total" lottery then
    Error.conflict "That many lottery slots are not left to reveal.";
  let* () =
    exec db "UPDATE SimSeason SET lotteryRevealedCount=? WHERE id=?"
      [ int next; int season.id ]
  in
  let+ after = admin db season in
  Office.change ~kind:"DRAFT_LOTTERY"
    ~summary:(Printf.sprintf "Revealed %d lottery slot(s)." count)
    ~before:lottery ~after:(Json.get "lottery" after) after

let pick db season id =
  let+ results =
    Catalog.picks ~admin:true db "d.id=? AND d.draftYear=?"
      [ int id; int season.League.year ]
  in
  single results

let resolution_state db id =
  one db
    [ "ownerTeamId"; "status"; "resolutionNotes"; "resolvedAt"; "pickNumber" ]
    "SELECT * FROM DraftPick WHERE id=?"
    [ int id ]

let require_on_clock db season pick_id =
  let+ on_clock = Catalog.on_the_clock db season.League.year in
  if on_clock <> Json.int pick_id then
    Error.conflict "This pick is not on the clock."

let resolve db season req body =
  ensure_draft season;
  let body =
    Input.object_ ~allow_actor:true
      [ "status"; "ownerTeam"; "reason" ]
      "body" body
  in
  let new_status =
    Input.require "status" (Input.enum_field [ "AVAILABLE"; "FORFEITED" ]) body
  in
  let owner =
    match new_status with
    | "AVAILABLE" -> Some (Input.require "ownerTeam" Input.team_field body)
    | _ ->
        if Json.has "ownerTeam" body then
          Error.invalid ~field:"ownerTeam"
            "Omit ownerTeam when passing or forfeiting a pick.";
        None
  in
  let reason = Input.require "reason" Input.note body in
  let pick_id = Input.param_id req in
  let* before = pick db season pick_id in
  let status = League.string "status" before in
  let pass = status = "AVAILABLE" && new_status = "FORFEITED" in
  let* () =
    if pass then require_on_clock db season pick_id
    else if status = "UNRESOLVED" then Lwt.return_unit
    else Error.conflict "Only unresolved picks can be adjudicated."
  in
  let* team =
    match owner with
    | None when pass ->
        let+ id = League.team_id db (League.string "ownerTeam" before) in
        Some id
    | None -> Lwt.return_none
    | Some team ->
        let+ id =
          Error.body_reference "ownerTeam" (fun () -> League.team_id db team)
        in
        Some id
  in
  let* prior = resolution_state db pick_id in
  let* () =
    exec db
      ("UPDATE DraftPick SET \
        status=?,ownerTeamId=?,resolutionNotes=?,resolvedAt=CASE WHEN ? THEN \
        resolvedAt ELSE " ^ now ^ " END WHERE id=?")
      [ text new_status; option int team; text reason; bool pass; int pick_id ]
  in
  let* result = pick db season pick_id in
  let+ adjudicated = resolution_state db pick_id in
  let kind = if pass then "DRAFT_PICK_PASSED" else "DRAFT_PICK_RESOLVED" in
  Office.change ~kind ~pick:pick_id ~teams:(Option.to_list team) ~summary:reason
    ~public:true
    ~before:(Json.extend before [ ("resolutionState", prior) ])
    ~after:(Json.extend result [ ("resolutionState", adjudicated) ])
    result

let select db season req body =
  ensure_draft season;
  let body =
    Input.object_ ~allow_actor:true [ "prospectId"; "moraleBoost" ] "body" body
  in
  let prospect = Input.require "prospectId" Input.int_field body in
  let morale =
    Input.optional "moraleBoost" Input.a_bool body |> Input.default false
  in
  let pick_id = Input.param_id req in
  let* () = require_on_clock db season pick_id in
  let* before = pick db season pick_id in
  if League.string "status" before <> "AVAILABLE" then
    Error.conflict "Resolve this pick before selecting a prospect.";
  let abbr = League.string "ownerTeam" before in
  let* team = League.team_id db abbr in
  let* player =
    Error.body_reference "prospectId" (fun () ->
        one db
          [ "id"; "name"; "openingSalaryCost" ]
          {sql|
        SELECT p.* FROM DraftProspect pr JOIN Player p ON p.id=pr.playerId
        WHERE pr.id=? AND pr.draftYear=?
          AND NOT EXISTS (SELECT 1 FROM DraftPick d WHERE d.selectedProspectId=pr.id)
          AND NOT EXISTS (SELECT 1 FROM RosterSpot r WHERE r.playerId=p.id)
      |sql}
          [ int prospect; int season.year ])
  in
  let salary = League.integer "openingSalaryCost" player in
  if salary > season.max_salary then
    Error.conflict "The rookie salary exceeds the individual maximum.";
  let player_id = League.integer "id" player in
  let* () =
    exec db
      "UPDATE DraftPick SET status='USED',selectedProspectId=?,moraleBoost=? \
       WHERE id=?"
      [ int prospect; bool morale; int pick_id ]
  in
  let* () = League.add_roster db ~team ~player:player_id in
  let* () = League.add_contract db season ~player:player_id ~salary in
  let* selected = pick db season pick_id in
  let* roster = League.roster_spot db player_id in
  let* contract = Catalog.contract db player_id in
  let selected =
    Json.extend selected
      [ ("rosterSpot", Option.get roster); ("contract", Option.get contract) ]
  in
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_SELECTION" ~pick:pick_id ~player:player_id
    ~teams:[ team ] ~public:true
    ~summary:
      (League.sentence (abbr ^ " drafted " ^ League.string "name" player))
    ~before ~after:selected result

let undo_selection db season row =
  let player = League.integer "playerId" row in
  let pick_id = League.integer "id" row in
  let saved = Json.get "after" row in
  let* roster = League.roster_spot db player in
  let* contract = Catalog.contract db player in
  let* edits =
    scalar_int db
      {sql|SELECT EXISTS(SELECT 1 FROM LeagueTransaction a
        WHERE a.id>? AND a.rolledBackById IS NULL AND
        ((a.playerId=? AND a.kind IN ('ROSTER_EDIT','CONTRACT_EDIT','PLAYER_RELEASED','FREE_AGENT_SIGNED'))
          OR (a.kind IN ('TRADE_APPROVED','TRADE_REVERTED') AND EXISTS (
            SELECT 1 FROM TradeAsset t WHERE t.tradeId=a.tradeId AND t.playerId=?)))) AS value|sql}
      [ int (League.integer "auditId" row); int player; int player ]
  in
  let* expected_roster, expected_contract =
    if Json.has "rosterSpot" saved then
      Lwt.return (Json.get "rosterSpot" saved, Json.get "contract" saved)
    else
      let+ salary =
        scalar_int db "SELECT openingSalaryCost AS value FROM Player WHERE id=?"
          [ int player ]
      in
      Json.
        ( obj
            [
              ("teamId", get "ownerTeamId" row);
              ("rotationOrder", null);
              ("targetMinutes", null);
              ("isStarter", bool false);
            ],
          obj
            [
              ("status", string "ACTIVE");
              ("salaryCost", int salary);
              ("startSeasonYear", int season.League.year);
              ("endSeasonYear", null);
            ] )
  in
  if
    edits <> 0
    || roster <> Some expected_roster
    || contract <> Some expected_contract
  then
    Error.conflict
      "A drafted player's roster or contract has changed since selection.";
  let* () =
    exec db "DELETE FROM PlayerContract WHERE playerId=?" [ int player ]
  in
  let* () = exec db "DELETE FROM RosterSpot WHERE playerId=?" [ int player ] in
  exec db
    "UPDATE DraftPick SET \
     status='AVAILABLE',selectedProspectId=NULL,moraleBoost=0 WHERE id=?"
    [ int pick_id ]

let undo_pick db season row =
  match League.string "kind" row with
  | "DRAFT_SELECTION" -> undo_selection db season row
  | kind ->
      let id = League.integer "id" row in
      let before = Json.get "before" row in
      let prior = Json.get "resolutionState" before in
      let after = Json.get "after" row in
      let saved = Json.get "resolutionState" after in
      let* current = resolution_state db id in
      let* () =
        if saved <> Json.null && current <> saved then
          Error.conflict "The pick has changed since adjudication.";
        if kind <> "DRAFT_PICK_RESOLVED" then Lwt.return_unit
        else
          let+ used =
            scalar_int db
              {sql|SELECT EXISTS(SELECT 1 FROM TradeAsset t JOIN Trade r ON r.id=t.tradeId
              WHERE t.draftPickId=? AND r.status IN ('PENDING','APPROVED')) AS value|sql}
              [ int id ]
          in
          if used <> 0 then Error.conflict "A trade depends on this pick."
      in
      let* owner =
        if prior <> Json.null then
          Lwt.return (League.nullable_int (Json.get "ownerTeamId" prior))
        else
          match Json.get "ownerTeam" before with
          | `String team ->
              let+ id = League.team_id db team in
              int id
          | _ -> Lwt.return Null
      in
      let field key =
        Json.get key (if prior = Json.null then before else prior)
      in
      let parameter = function
        | `String value -> text value
        | `Int value -> int value
        | _ -> Null
      in
      exec db
        ("UPDATE DraftPick SET \
          status=?,ownerTeamId=?,resolutionNotes=?,resolvedAt="
        ^ (if kind = "DRAFT_PICK_PASSED" then "resolvedAt" else "?")
        ^ " WHERE id=?")
        ([
           parameter (field "status");
           owner;
           parameter (field "resolutionNotes");
         ]
        @ (if kind = "DRAFT_PICK_PASSED" then []
           else [ parameter (field "resolvedAt") ])
        @ [ int id ])

let undo db season _req body =
  ensure_draft season;
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* actions = completed_picks db season in
  let selection =
    match actions with
    | [] -> Error.conflict "No NBA draft pick can be undone."
    | latest :: _ -> latest
  in
  let pick_id = League.integer "id" selection in
  let* before = pick db season pick_id in
  let* () = undo_pick db season selection in
  let* after = pick db season pick_id in
  let player =
    match Json.get "playerId" selection with `Int id -> Some id | _ -> None
  in
  let kind = League.string "kind" selection in
  let* teams =
    [ Json.get "ownerTeam" before; Json.get "ownerTeam" after ]
    |> List.sort_uniq compare
    |> Lwt_list.filter_map_s (function
      | `String team ->
          let+ id = League.team_id db team in
          Some id
      | _ -> Lwt.return_none)
  in
  let+ result = admin db season in
  Office.change ~kind ~pick:pick_id ?player ~teams
    ~reverts:(League.integer "auditId" selection)
    ~public:true ~summary:"Undid the last NBA draft pick." ~before ~after result

let reset_actions db season _req body =
  ensure_draft season;
  let body = Input.object_ ~allow_actor:true [ "confirmation" ] "body" body in
  Input.confirmation "RESET" body;
  let* selections = completed_picks db season in
  let selections =
    List.filter
      (fun row ->
        League.string "kind" row <> "DRAFT_PICK_RESOLVED"
        || Json.get "status" (Json.get "after" row) = Json.string "FORFEITED")
      selections
  in
  if selections = [] then Error.conflict "There are no picks to reset.";
  Lwt.return selections

let reset db season req body =
  let* selections = reset_actions db season req body in
  let* () = Lwt_list.iter_s (undo_pick db season) selections in
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_RESET" ~public:true
    ~supersedes:(List.map (League.integer "auditId") selections)
    ~summary:"Reset the NBA draft selections, passes and forfeitures."
    ~before:(Json.list (List.map (Json.get "id") selections))
    ~after:(Json.list []) result
