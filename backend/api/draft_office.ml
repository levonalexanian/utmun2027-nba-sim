open Db
open Engine.Phase
module Rules = Engine.Draft_rules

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
    ({sql|
      SELECT d.id, a.kind, a.playerId, d.ownerTeamId, a.id AS auditId, a."before", a."after"
      FROM DraftPick d
      JOIN LeagueTransaction a ON a.id=(
        SELECT candidate.id FROM LeagueTransaction candidate WHERE candidate.draftPickId=d.id
          AND ((d.status='USED' AND candidate.kind='DRAFT_SELECTION')
            OR (d.status='FORFEITED' AND candidate.kind='DRAFT_PICK_PASSED')
            OR (d.status IN ('AVAILABLE','FORFEITED') AND candidate.kind='DRAFT_PICK_RESOLVED'))
          AND candidate.isPublic=1 AND candidate.revertsId IS NULL AND |sql}
    ^ Audit_sql.unreversed "candidate"
    ^ {sql| ORDER BY candidate.id DESC LIMIT 1)
      WHERE d.draftYear=? ORDER BY a.id DESC
    |sql}
    )
    [ int season.League.year ]

let board db season =
  let* draft = admin db season in
  let* actions = completed_picks db season in
  let* caps = League.caps db season in
  let+ teams =
    rows db [ "id"; "abbreviation" ] "SELECT id,abbreviation FROM Team" []
  in
  let payroll team =
    ( League.string "abbreviation" team,
      League.cap_json season (List.assoc (League.integer "id" team) caps) )
  in
  let action row =
    Json.obj
      (List.map
         (fun field -> (field, Json.get field row))
         [ "auditId"; "kind"; "id" ])
  in
  Json.extend draft
    [
      ("actions", Json.list (List.map action actions));
      ("caps", Json.obj (List.map payroll teams));
    ]

let stale () =
  Error.conflict ~code:"STALE_DRAFT"
    "The draft changed. Review the updated board."

let draft_body season fields body =
  let body =
    Input.object_ ~allow_actor:true ("expectedSeasonYear" :: fields) "body" body
  in
  if
    Input.patch_value "expectedSeasonYear" Input.positive_int_field body
      season.League.year
    <> season.year
  then stale ();
  body

let check_number body pick =
  if
    Json.has "expectedPickNumber" body
    && Json.get "expectedPickNumber" body <> Json.get "pickNumber" pick
  then stale ()

let initial_order db season _req body =
  ensure_draft season;
  if season.League.year <> Rules.opening_year then
    Error.conflict "Only the 2026 draft uses manual expansion slots.";
  let body = Input.object_ ~allow_actor:true [ "expansionPicks" ] "body" body in
  let decode name item =
    let item = Input.object_ [ "team"; "round"; "pickNumber" ] name item in
    let team =
      Input.require ~at:name "team" (Input.enum_field [ "SEA"; "LVJ" ]) item
    in
    let round =
      Input.require ~at:name "round"
        (Input.int_field ?min:None ~max:Rules.rounds)
        item
    in
    let pick =
      Input.require ~at:name "pickNumber"
        (Input.int_field ?min:None ~max:Rules.picks)
        item
    in
    if Rules.round_for_pick pick <> round then
      Error.invalid ~field:name
        "An expansion pick must be assigned within its round.";
    ((team, round), pick)
  in
  let expansion =
    Input.require "expansionPicks" (Input.an_array ~max:4 decode) body
  in
  if List.length expansion <> 4 then
    Error.invalid ~field:"expansionPicks"
      "Assign both rounds for Seattle and Las Vegas.";
  List.iteri
    (fun index (team, position) ->
      let prior = List.take index expansion in
      if List.mem_assoc team prior then
        Error.invalid
          ~field:(Printf.sprintf "expansionPicks[%d].team" index)
          "Assign each expansion team once per round.";
      if List.exists (fun (_, slot) -> slot = position) prior then
        Error.invalid
          ~field:(Printf.sprintf "expansionPicks[%d].pickNumber" index)
          "Assign each expansion pick number only once.")
    expansion;
  let positions = List.map snd expansion in
  let* before = admin db season in
  let picks = Json.get "picks" before |> Json.as_list in
  if List.length picks <> Rules.picks then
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
    let slots =
      List.init Rules.teams (fun i ->
          Rules.pick_number ~round ~position:(i + 1))
    in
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
  let positions = round_order 1 @ round_order 2 in
  if
    List.for_all
      (fun pick ->
        Json.get "pickNumber" pick
        = Json.int (List.assoc (League.integer "id" pick) positions))
      picks
  then Error.conflict "The draft order is unchanged.";
  let* () = set_positions db season.year positions in
  let+ after = admin db season in
  Office.change ~kind:Draft_pick_resolved
    ~summary:"Set Seattle and Las Vegas draft slots."
    ~before:(Json.get "picks" before) ~after:(Json.get "picks" after) after

let assign_lottery_positions db (season : League.season)
    (plan : Engine.Db.lottery_plan) =
  let lottery =
    List.map
      (fun (pick : Engine.Lottery.lottery_pick) -> pick.team_id)
      plan.picks
  in
  let worst_first = plan.worst_first in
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
    List.length picks <> Rules.picks
    || List.length first <> Rules.teams
    || List.length lottery <> Rules.lottery_slots
  then
    Error.conflict
      "The draft is missing seeded pick assets or prior-season standings.";
  let order =
    List.mapi (fun i team -> ((1, team), i + 1)) first
    @ List.mapi
        (fun i team ->
          ((2, team), Rules.pick_number ~round:2 ~position:(i + 1)))
        worst_first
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
  let _ = draft_body season [] body in
  let* ran =
    scalar_int db
      "SELECT lotterySeed IS NOT NULL AS value FROM SimSeason WHERE id=?"
      [ int season.id ]
  in
  if ran <> 0 then Error.conflict "The lottery has already run.";
  let* plan = Engine_backend.lottery db ~season_id:season.id in
  let* () = assign_lottery_positions db season plan in
  let+ after = admin db season in
  Office.change ~kind:Draft_lottery ~summary:"Ran the draft lottery."
    ~before:
      (Json.obj [ ("ran", Json.bool false); ("revealedCount", Json.int 0) ])
    ~after:(Json.get "lottery" after) after

let reveal_lottery db season _req body =
  League.demand_phase season [ Draft_lottery ];
  let body =
    Input.object_ ~allow_actor:true
      [ "count"; "expectedRevealedCount"; "expectedSeasonYear" ]
      "body" body
  in
  let count =
    Input.optional "count"
      (Input.int_field ?min:None ~max:Rules.lottery_slots)
      body
    |> Option.value ~default:1
  in
  let* before = admin db season in
  let lottery = Json.get "lottery" before in
  if not (League.boolean "ran" lottery) then
    Error.conflict "Run the lottery before revealing slots.";
  let revealed = League.integer "revealedCount" lottery in
  if
    Input.require "expectedSeasonYear" Input.positive_int_field body
    <> season.year
    || Input.require "expectedRevealedCount"
         (Input.int_field ~min:0 ~max:Rules.lottery_slots)
         body
       <> revealed
  then
    Error.conflict
      "The lottery has changed. Refresh the board before revealing another \
       slot.";
  let next = revealed + count in
  if next > League.integer "total" lottery then
    Error.conflict "That many lottery slots are not left to reveal.";
  let* () =
    exec db "UPDATE SimSeason SET lotteryRevealedCount=? WHERE id=?"
      [ int next; int season.id ]
  in
  let+ after = admin db season in
  Office.change ~kind:Draft_lottery
    ~summary:(Printf.sprintf "Revealed %d lottery slot(s)." count)
    ~before:lottery ~after:(Json.get "lottery" after) after

let pick db season id =
  let+ results =
    Catalog.picks ~admin:true db "d.id=? AND d.draftYear=?"
      [ int id; int season.League.year ]
  in
  resource "That pick does not exist in this draft." results

let resolution_state db id =
  one db
    [ "ownerTeamId"; "status"; "resolutionNotes"; "resolvedAt" ]
    "SELECT * FROM DraftPick WHERE id=?"
    [ int id ]

let require_on_clock db season pick_id =
  let+ on_clock = Catalog.on_the_clock db season.League.year in
  if on_clock <> Json.int pick_id then
    Error.conflict "This pick is not on the clock."

let involved before after =
  match
    [ Json.get "ownerTeam" before; Json.get "ownerTeam" after ]
    |> List.filter_map (function `String team -> Some team | _ -> None)
  with
  | [] -> [ League.string "originalTeam" before ]
  | owners -> owners

let team_ids db teams =
  List.sort_uniq String.compare teams |> Lwt_list.map_s (League.team_id db)

let describe pick =
  Printf.sprintf "%d %s round %d pick%s"
    (League.integer "year" pick)
    (League.string "originalTeam" pick)
    (League.integer "round" pick)
    (match Json.get "pickNumber" pick with
    | `Int n -> Printf.sprintf " #%d" n
    | _ -> "")

let check_owner body pick =
  if
    Input.require "expectedOwnerTeam" Input.team_field body
    <> League.string "ownerTeam" pick
  then
    Error.conflict
      "The pick changed hands. Refresh the board and confirm the new owner."

let resolve db season req body =
  ensure_draft season;
  let body =
    Input.object_ ~allow_actor:true
      [
        "status";
        "ownerTeam";
        "reason";
        "expectedStatus";
        "expectedOwnerTeam";
        "expectedPickNumber";
      ]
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
  let ruling_pick () =
    let+ results =
      Catalog.picks ~admin:true db "d.id=? AND d.draftYear>=?"
        [ int pick_id; int season.League.year ]
    in
    resource "That pick does not exist in this or a future draft." results
  in
  let* before = ruling_pick () in
  check_number body before;
  let status = League.string "status" before in
  if
    League.integer "year" before <> season.year
    && (status <> "UNRESOLVED" || new_status <> "AVAILABLE")
  then
    Error.conflict "Only ownership of unresolved future picks may be settled.";
  if
    Input.require "expectedStatus"
      (Input.enum_field [ "AVAILABLE"; "UNRESOLVED" ])
      body
    <> status
  then
    Error.conflict
      "The pick status changed. Refresh the board and review the ruling.";
  let pass = status = "AVAILABLE" && new_status = "FORFEITED" in
  let* () =
    if pass then (
      check_owner body before;
      require_on_clock db season pick_id)
    else if status = "UNRESOLVED" then (
      if
        Json.has "expectedOwnerTeam" body
        && Json.get "expectedOwnerTeam" body <> Json.get "ownerTeam" before
      then stale ();
      Lwt.return_unit)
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
  let* result = ruling_pick () in
  let* teams = team_ids db (involved before result) in
  let+ adjudicated = resolution_state db pick_id in
  let kind =
    Engine.Audit_kind.(if pass then Draft_pick_passed else Draft_pick_resolved)
  in
  let decision =
    match owner with
    | Some team -> "awarded to " ^ team
    | None when pass -> "passed by " ^ League.string "ownerTeam" before
    | None -> "forfeited"
  in
  Office.change ~kind ~pick:pick_id ~teams
    ~summary:(describe before ^ " " ^ decision ^ ". " ^ reason)
    ~public:true
    ~before:(Json.extend before [ ("resolutionState", prior) ])
    ~after:(Json.extend result [ ("resolutionState", adjudicated) ])
    result

let select db season req body =
  ensure_draft season;
  let body =
    Input.object_ ~allow_actor:true
      [ "prospectId"; "moraleBoost"; "expectedOwnerTeam"; "expectedPickNumber" ]
      "body" body
  in
  let prospect = Input.require "prospectId" Input.positive_int_field body in
  let morale =
    Input.optional "moraleBoost" Input.a_bool body
    |> Option.value ~default:false
  in
  let pick_id = Input.param_id req in
  let* before = pick db season pick_id in
  let* () = require_on_clock db season pick_id in
  if League.string "status" before <> "AVAILABLE" then
    Error.conflict "Resolve this pick before selecting a prospect.";
  check_owner body before;
  check_number body before;
  let abbr = League.string "ownerTeam" before in
  let* team = League.team_id db abbr in
  let* player =
    Error.body_reference "prospectId" (fun () ->
        let+ available =
          rows db
            [ "id"; "name"; "openingSalaryCost" ]
            {sql|
        SELECT p.* FROM DraftProspect pr JOIN Player p ON p.id=pr.playerId
        WHERE pr.id=? AND pr.draftYear=?
          AND NOT EXISTS (SELECT 1 FROM DraftPick d WHERE d.selectedProspectId=pr.id)
          AND NOT EXISTS (SELECT 1 FROM RosterSpot r WHERE r.playerId=p.id)
      |sql}
            [ int prospect; int season.year ]
        in
        resource "That prospect is unavailable in this draft." available)
  in
  let salary = League.integer "openingSalaryCost" player in
  League.ensure_draft_salary season salary;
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
  Office.change ~kind:Draft_selection ~pick:pick_id ~player:player_id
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
  let* blocker =
    maybe db [ "tradeId" ]
      "SELECT tradeId FROM TradeAsset t JOIN Trade r ON r.id=t.tradeId WHERE \
       t.playerId=? AND r.status='PENDING' ORDER BY tradeId LIMIT 1"
      [ int player ]
  in
  Option.iter
    (fun details ->
      Error.conflict ~code:"TRADE_DEPENDENCY" ~details
        "A pending trade depends on this drafted player.")
    blocker;
  let* edits =
    scalar_int db
      ({sql|SELECT EXISTS(SELECT 1 FROM LeagueTransaction a
        WHERE a.id>? AND |sql}
     ^ Audit_sql.unreversed "a"
     ^ {sql| AND
        ((a.playerId=? AND a.kind IN ('ROSTER_EDIT','CONTRACT_EDIT','PLAYER_RELEASED','FREE_AGENT_SIGNED'))
          OR (a.kind='TRADE_APPROVED' AND EXISTS (
            SELECT 1 FROM TradeAsset t JOIN Trade r ON r.id=t.tradeId
            WHERE t.tradeId=a.tradeId AND t.playerId=? AND r.status='APPROVED')))) AS value|sql}
      )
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

type pick_state = {
  status : string;
  owner : [ `Id of int | `Abbreviation of string ] option;
  notes : string option;
  resolved_at : Db.parameter;
}

type draft_event =
  | Selection of Json.t
  | Pass of pick_state * pick_state option
  | Resolution of pick_state * pick_state option

let malformed_event () =
  Error.conflict ~code:"DRAFT_HISTORY_INVALID"
    "The saved draft action is incomplete."

let read_state ~legacy row =
  let status =
    match Json.get "status" row with
    | `String (("AVAILABLE" | "FORFEITED" | "UNRESOLVED") as status) -> status
    | _ -> malformed_event ()
  in
  let owner =
    match
      (legacy, Json.get (if legacy then "ownerTeam" else "ownerTeamId") row)
    with
    | _, `Null -> None
    | false, `Int id -> Some (`Id id)
    | true, `String abbr -> Some (`Abbreviation abbr)
    | _ -> malformed_event ()
  in
  let notes =
    match Json.get "resolutionNotes" row with
    | `Null -> None
    | `String note -> Some note
    | _ -> malformed_event ()
  in
  let resolved_at =
    match Json.get "resolvedAt" row with
    | `Null -> Null
    | `Int value -> int value
    | `String value -> text value
    | _ -> malformed_event ()
  in
  { status; owner; notes; resolved_at }

let draft_event row =
  let adjudication make expected =
    let before = Json.get "before" row in
    let prior =
      match Json.get "resolutionState" before with
      | `Null -> read_state ~legacy:true before
      | state -> read_state ~legacy:false state
    in
    if prior.status <> expected then malformed_event ();
    let saved =
      match Json.get "resolutionState" (Json.get "after" row) with
      | `Null -> None
      | state -> Some (read_state ~legacy:false state)
    in
    make (prior, saved)
  in
  match (League.string "kind" row, Json.get "playerId" row) with
  | "DRAFT_SELECTION", `Int _ -> Selection row
  | "DRAFT_PICK_PASSED", _ ->
      adjudication (fun (prior, saved) -> Pass (prior, saved)) "AVAILABLE"
  | "DRAFT_PICK_RESOLVED", _ ->
      adjudication
        (fun (prior, saved) -> Resolution (prior, saved))
        "UNRESOLVED"
  | _ -> malformed_event ()

let require_pick_state db id saved ~only_pass_fields =
  match saved with
  | None -> Lwt.return_unit
  | Some saved ->
      let+ current = resolution_state db id in
      let current = read_state ~legacy:false current in
      let unchanged =
        if only_pass_fields then
          current.status = saved.status && current.notes = saved.notes
        else current = saved
      in
      if not unchanged then
        Error.conflict "The pick has changed since adjudication."

let undo_pick db season row =
  let id = League.integer "id" row in
  match draft_event row with
  | Selection saved -> undo_selection db season saved
  | Pass (prior, saved) ->
      let* () = require_pick_state db id saved ~only_pass_fields:true in
      exec db "UPDATE DraftPick SET status=?,resolutionNotes=? WHERE id=?"
        [ text prior.status; option text prior.notes; int id ]
  | Resolution (prior, saved) ->
      let* () = require_pick_state db id saved ~only_pass_fields:false in
      let* used =
        scalar_int db
          {sql|SELECT EXISTS(SELECT 1 FROM TradeAsset t JOIN Trade r ON r.id=t.tradeId
          WHERE t.draftPickId=? AND r.status IN ('PENDING','APPROVED')) AS value|sql}
          [ int id ]
      in
      if used <> 0 then Error.conflict "A trade depends on this pick.";
      let* owner =
        match prior.owner with
        | None -> Lwt.return Null
        | Some (`Id id) -> Lwt.return (int id)
        | Some (`Abbreviation abbr) -> Lwt.map int (League.team_id db abbr)
      in
      exec db
        "UPDATE DraftPick SET \
         status=?,ownerTeamId=?,resolutionNotes=?,resolvedAt=? WHERE id=?"
        [
          text prior.status;
          owner;
          option text prior.notes;
          prior.resolved_at;
          int id;
        ]

let undo db season _req body =
  ensure_draft season;
  let body = draft_body season [ "expectedAuditId" ] body in
  let* actions = completed_picks db season in
  let selection =
    match actions with
    | [] -> Error.conflict "No NBA draft pick can be undone."
    | latest :: _ -> latest
  in
  let latest = League.integer "auditId" selection in
  if
    Input.patch_value "expectedAuditId" Input.positive_int_field body latest
    <> latest
  then stale ();
  let pick_id = League.integer "id" selection in
  let* before = pick db season pick_id in
  let* () = undo_pick db season selection in
  let* after = pick db season pick_id in
  let player =
    match Json.get "playerId" selection with `Int id -> Some id | _ -> None
  in
  let kind =
    League.string "kind" selection |> Engine.Audit_kind.of_string |> Option.get
  in
  let* teams = team_ids db (involved before after) in
  let action =
    match kind with
    | Draft_pick_passed -> "pass"
    | Draft_pick_resolved -> "ruling"
    | _ -> "selection"
  in
  let+ result = admin db season in
  Office.change ~kind ~pick:pick_id ?player ~teams
    ~reverts:(League.integer "auditId" selection)
    ~public:true
    ~summary:("Undid the " ^ action ^ " for the " ^ describe before ^ ".")
    ~before ~after result

let reset_actions db season _req body =
  ensure_draft season;
  let body = draft_body season [ "confirmation"; "expectedAuditIds" ] body in
  Input.confirmation "RESET" body;
  let* selections = completed_picks db season in
  let selections =
    List.filter
      (fun row ->
        League.string "kind" row <> "DRAFT_PICK_RESOLVED"
        || Json.get "status" (Json.get "after" row) = Json.string "FORFEITED")
      selections
  in
  let ids = List.map (League.integer "auditId") selections in
  if
    Input.patch_value "expectedAuditIds"
      (Input.an_array Input.positive_int_field)
      body ids
    <> ids
  then stale ();
  if selections = [] then Error.conflict "There are no picks to reset.";
  Lwt.return selections

let reset db season req body =
  let* selections = reset_actions db season req body in
  let affected board =
    let ids = List.map (Json.get "id") selections in
    Json.get "picks" board |> Json.as_list
    |> List.filter (fun row -> List.mem (Json.get "id" row) ids)
  in
  let* before = admin db season |> Lwt.map affected in
  let* () = Lwt_list.iter_s (undo_pick db season) selections in
  let* result = admin db season in
  let after = affected result in
  let+ teams = team_ids db (List.map2 involved before after |> List.concat) in
  Office.change ~kind:Draft_reset ~public:true
    ~supersedes:(List.map (League.integer "auditId") selections)
    ~summary:"Reset the NBA draft selections, passes and forfeitures." ~teams
    ~before:(Json.list before) ~after:(Json.list after) result
