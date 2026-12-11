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
  let* passed =
    scalar_int db
      {sql|SELECT COUNT(*) AS value FROM DraftPick d WHERE d.draftYear=? AND d.status='FORFEITED'
        AND EXISTS (SELECT 1 FROM LeagueTransaction a WHERE a.draftPickId=d.id AND a.kind='DRAFT_PICK_PASSED'
          AND a.rolledBackById IS NULL AND a.revertsId IS NULL
          AND NOT EXISTS (SELECT 1 FROM LeagueTransaction r WHERE r.revertsId=a.id AND r.rolledBackById IS NULL))|sql}
      [ int season.year ]
  in
  if
    passed > 0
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
  let owner = Input.optional "ownerTeam" Input.team_field body in
  let reason = Input.require "reason" Input.note body in
  let pick_id = Input.param_id req in
  let* before = pick db season pick_id in
  let status = League.string "status" before in
  let pass = status = "AVAILABLE" && new_status = "FORFEITED" in
  let* () =
    if pass then (
      let+ board = admin db season in
      if Json.get "onTheClock" board <> Json.int pick_id then
        Error.conflict "This pick is not on the clock.")
    else if status = "UNRESOLVED" then Lwt.return_unit
    else Error.conflict "Only unresolved picks can be adjudicated."
  in
  if new_status = "AVAILABLE" <> Option.is_some owner then
    Error.invalid
      "An available pick requires an owner. A forfeited pick requires a null \
       owner.";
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
  let* () =
    exec db
      ("UPDATE DraftPick SET \
        status=?,ownerTeamId=?,resolutionNotes=?,resolvedAt=CASE WHEN ? THEN \
        resolvedAt ELSE " ^ now ^ " END WHERE id=?")
      [ text new_status; option int team; text reason; bool pass; int pick_id ]
  in
  let+ result = pick db season pick_id in
  let kind = if pass then "DRAFT_PICK_PASSED" else "DRAFT_PICK_RESOLVED" in
  Office.change ~kind ~pick:pick_id ~teams:(Option.to_list team) ~summary:reason
    ~public:true ~before ~after:result result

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
  let* board = admin db season in
  if Json.get "onTheClock" board <> Json.int pick_id then
    Error.conflict "This pick is not on the clock.";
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
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_SELECTION" ~pick:pick_id ~player:player_id
    ~teams:[ team ] ~public:true
    ~summary:(abbr ^ " drafted " ^ League.string "name" player ^ ".")
    ~before ~after:selected result

let completed_picks db season =
  rows ~json:[ "before" ] db
    [
      "id";
      "playerId";
      "ownerTeamId";
      "rosterTeam";
      "startSeasonYear";
      "auditId";
      "before";
    ]
    {sql|
      SELECT d.id,p.playerId,d.ownerTeamId,r.teamId AS rosterTeam,c.startSeasonYear,
        a.id AS auditId, a."before"
      FROM DraftPick d LEFT JOIN DraftProspect p ON p.id=d.selectedProspectId
      LEFT JOIN RosterSpot r ON r.playerId=p.playerId
      LEFT JOIN PlayerContract c ON c.playerId=p.playerId
      JOIN LeagueTransaction a ON a.id=(
        SELECT candidate.id FROM LeagueTransaction candidate WHERE candidate.draftPickId=d.id
          AND candidate.kind=CASE d.status WHEN 'USED' THEN 'DRAFT_SELECTION' ELSE 'DRAFT_PICK_PASSED' END
          AND candidate.isPublic=1 AND candidate.rolledBackById IS NULL AND candidate.revertsId IS NULL
          AND NOT EXISTS (SELECT 1 FROM LeagueTransaction undo WHERE undo.revertsId=candidate.id AND undo.rolledBackById IS NULL)
        ORDER BY candidate.id DESC LIMIT 1)
      WHERE d.draftYear=? AND d.status IN ('USED','FORFEITED') ORDER BY d.pickNumber DESC
    |sql}
    [ int season.League.year ]

let undo_selection db season row =
  if
    Json.get "rosterTeam" row <> Json.get "ownerTeamId" row
    || Json.get "startSeasonYear" row <> Json.int season.League.year
  then
    Error.conflict
      "A drafted player's roster or contract has changed since selection.";
  let player = League.integer "playerId" row in
  let pick_id = League.integer "id" row in
  let* () =
    exec db "DELETE FROM PlayerContract WHERE playerId=?" [ int player ]
  in
  let* () = exec db "DELETE FROM RosterSpot WHERE playerId=?" [ int player ] in
  exec db
    "UPDATE DraftPick SET \
     status='AVAILABLE',selectedProspectId=NULL,moraleBoost=0 WHERE id=?"
    [ int pick_id ]

let undo_pick db season row =
  match Json.get "playerId" row with
  | `Int _ -> undo_selection db season row
  | _ ->
      let before = Json.get "before" row in
      let notes = Json.get "resolutionNotes" before in
      exec db
        "UPDATE DraftPick SET status='AVAILABLE',resolutionNotes=? WHERE id=?"
        [
          (match notes with `String value -> text value | _ -> Null);
          int (League.integer "id" row);
        ]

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
  let+ result = admin db season in
  let player =
    match Json.get "playerId" selection with `Int id -> Some id | _ -> None
  in
  let kind =
    if Option.is_some player then "DRAFT_SELECTION" else "DRAFT_PICK_PASSED"
  in
  Office.change ~kind ~pick:pick_id ?player
    ~teams:[ League.integer "ownerTeamId" selection ]
    ~reverts:(League.integer "auditId" selection)
    ~public:true ~summary:"Undid the last NBA draft pick." ~before ~after result

let reset db season _req body =
  ensure_draft season;
  let body = Input.object_ ~allow_actor:true [ "confirmation" ] "body" body in
  Input.confirmation "RESET" body;
  let* selections = completed_picks db season in
  if selections = [] then Error.conflict "There are no picks to reset.";
  let* () = Lwt_list.iter_s (undo_pick db season) selections in
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_RESET" ~public:true
    ~supersedes:(List.map (League.integer "auditId") selections)
    ~summary:"Reset the NBA draft selections and passes."
    ~before:(Json.list (List.map (Json.get "id") selections))
    ~after:(Json.list []) result
