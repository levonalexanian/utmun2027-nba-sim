open Db

let admin db season = Catalog.draft ~admin:true db (Some season.League.year)
let ensure_draft season = League.demand_phase season [ "DRAFT" ]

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
  if List.exists (fun pick -> League.string "status" pick = "USED") picks then
    Error.conflict "The order cannot be edited after a pick has been used.";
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
  let* order = Engine_backend.team_order db ~season_id:previous.id in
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
  League.demand_phase season [ "DRAFT_LOTTERY" ];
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
  League.demand_phase season [ "DRAFT_LOTTERY" ];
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
  if League.string "status" before <> "UNRESOLVED" then
    Error.conflict "Only unresolved picks can be adjudicated.";
  if new_status = "AVAILABLE" <> Option.is_some owner then
    Error.invalid
      "An available pick requires an owner. A forfeited pick requires a null \
       owner.";
  let* team =
    match owner with
    | None -> Lwt.return_none
    | Some team -> Lwt.map Option.some (League.team_id db team)
  in
  let* () =
    exec db
      ("UPDATE DraftPick SET \
        status=?,ownerTeamId=?,resolutionNotes=?,resolvedAt=" ^ now
     ^ " WHERE id=?")
      [ text new_status; option int team; text reason; int pick_id ]
  in
  let+ result = pick db season pick_id in
  Office.change ~kind:"DRAFT_PICK_RESOLVED" ~pick:pick_id
    ~teams:(Option.to_list team) ~summary:reason ~public:true ~before
    ~after:result result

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
    one db
      [ "id"; "name"; "openingSalaryCost" ]
      {sql|
        SELECT p.* FROM DraftProspect pr JOIN Player p ON p.id=pr.playerId
        WHERE pr.id=? AND pr.draftYear=?
          AND NOT EXISTS (SELECT 1 FROM DraftPick d WHERE d.selectedProspectId=pr.id)
          AND NOT EXISTS (SELECT 1 FROM RosterSpot r WHERE r.playerId=p.id)
      |sql}
      [ int prospect; int season.year ]
  in
  let salary = League.integer "openingSalaryCost" player in
  let player_id = League.integer "id" player in
  let* caps = League.caps db season in
  League.room season (List.assoc team caps) ~salary ~abbr;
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

let used db season tail =
  rows db
    [ "id"; "playerId"; "ownerTeamId"; "rosterTeam"; "startSeasonYear" ]
    ({sql|
        SELECT d.id,p.playerId,d.ownerTeamId,r.teamId AS rosterTeam,c.startSeasonYear
        FROM DraftPick d JOIN DraftProspect p ON p.id=d.selectedProspectId
        LEFT JOIN RosterSpot r ON r.playerId=p.playerId LEFT JOIN PlayerContract c ON c.playerId=p.playerId
        WHERE d.draftYear=? AND d.status='USED' ORDER BY d.pickNumber DESC
    |sql}
   ^ tail)
    [ int season.League.year ]

let undo_pick db season row =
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

let undo db season _req body =
  ensure_draft season;
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* selections = used db season " LIMIT 1" in
  let selection =
    match selections with
    | [] -> Error.conflict "No NBA draft pick can be undone."
    | _ -> single selections
  in
  let pick_id = League.integer "id" selection in
  let* before = pick db season pick_id in
  let* original =
    count db
      "SELECT id AS value FROM LeagueTransaction WHERE draftPickId=? AND \
       kind='DRAFT_SELECTION' AND isPublic=1 ORDER BY id DESC LIMIT 1"
      [ int pick_id ]
  in
  let* () = undo_pick db season selection in
  let* after = pick db season pick_id in
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_SELECTION" ~pick:pick_id
    ~player:(League.integer "playerId" selection)
    ~teams:[ League.integer "ownerTeamId" selection ]
    ~reverts:original ~public:true ~summary:"Undid the last NBA draft pick."
    ~before ~after result

let reset db season _req body =
  ensure_draft season;
  let body = Input.object_ ~allow_actor:true [ "confirmation" ] "body" body in
  Input.confirmation "RESET" body;
  let* selections = used db season "" in
  if selections = [] then Error.conflict "There are no selections to reset.";
  let* () = Lwt_list.iter_s (undo_pick db season) selections in
  let+ result = admin db season in
  Office.change ~kind:"DRAFT_SELECTION" ~public:true
    ~summary:"Reset the NBA draft selections."
    ~before:(Json.list (List.map (Json.get "id") selections))
    ~after:(Json.list []) result
