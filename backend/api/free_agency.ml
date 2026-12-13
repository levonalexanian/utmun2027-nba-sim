open Db
open Engine.Phase

let bid_fields =
  [
    "id";
    "listingId";
    "team";
    "attempt";
    "salaryCost";
    "status";
    "notes";
    "createdAt";
    "decidedAt";
    "capRoomAfter";
  ]

let bidding_open season =
  season.League.phase = Free_agency && not season.deadline

let eligible_sql =
  {sql|(NOT EXISTS (SELECT 1 FROM FreeAgentAllowedTeam allowed WHERE allowed.freeAgentId=fa.id)
    OR EXISTS (SELECT 1 FROM FreeAgentAllowedTeam allowed WHERE allowed.freeAgentId=fa.id AND allowed.teamId=t.id))|sql}

type bid_issue =
  | Phase
  | Closed
  | Rostered
  | Contracted
  | Restricted
  | Capacity of League.capacity_issue

let eligibility_fields = [ "rostered"; "contracted"; "allowed"; "superseded" ]

let private_fields =
  [ "playerId"; "bidRound"; "listingStatus"; "rosterCount"; "spent" ]
  @ eligibility_fields

let bid_issue (season : League.season) row =
  if not (bidding_open season) then Some Phase
  else if
    League.string "listingStatus" row <> "AVAILABLE"
    || League.string "status" row <> "PENDING"
    || League.boolean "superseded" row
  then Some Closed
  else if League.boolean "rostered" row then Some Rostered
  else if League.boolean "contracted" row then Some Contracted
  else if not (League.boolean "allowed" row) then Some Restricted
  else
    League.capacity season
      (League.integer "rosterCount" row, League.integer "spent" row)
      ~salary:(League.integer "salaryCost" row)
    |> Option.map (fun issue -> Capacity issue)

let bid_rows ?proposed db season where args =
  let source, source_args =
    match proposed with
    | None -> ("FreeAgentBid", [])
    | Some (listing, team, salary) ->
        ( {sql|(SELECT 0 AS id,f.id AS freeAgentId,? AS teamId,? AS salaryCost,0 AS attempt,
          'PENDING' AS status,NULL AS notes,NULL AS createdAt,NULL AS decidedAt,f.bidRound
          FROM FreeAgent f WHERE f.id=?)|sql},
          [ int team; int salary; int listing ] )
  in
  rows ~booleans:eligibility_fields db
    (bid_fields @ private_fields)
    ("WITH payroll AS (" ^ League.payroll_sql ^ ") "
   ^ {sql|SELECT b.id,b.freeAgentId AS listingId,t.abbreviation AS team,b.attempt,b.salaryCost,b.status,b.notes,|sql}
   ^ timestamp "b.createdAt" ^ " AS createdAt, " ^ timestamp "b.decidedAt"
   ^ " AS decidedAt,"
   ^ {sql|CASE WHEN b.status='PENDING' THEN ? - pay.spent - b.salaryCost END AS capRoomAfter,
        fa.bidRound,fa.playerId,fa.status AS listingStatus,pay.rosterCount,pay.spent,
        r.playerId IS NOT NULL AS rostered,
        EXISTS(SELECT 1 FROM PlayerContract c WHERE c.playerId=fa.playerId) AS contracted,|sql}
   ^ eligible_sql ^ " AS allowed,"
    ^ (match proposed with None -> Bids.superseded | Some _ -> "0")
    ^ " AS superseded FROM " ^ source
    ^ {sql| b JOIN FreeAgent fa ON b.freeAgentId=fa.id
        JOIN Team t ON b.teamId=t.id JOIN payroll pay ON pay.teamId=t.id
        LEFT JOIN RosterSpot r ON r.playerId=fa.playerId
        WHERE fa.seasonId=? AND b.bidRound=fa.bidRound AND |sql}
    ^ where)
    ([ int season.League.year; int season.year; Null; int season.salary_cap ]
    @ source_args
    @ [ int season.id ]
    @ args)

let bids db season where args =
  let+ rows = bid_rows db season where args in
  List.map
    (fun row ->
      let valid = Option.is_none (bid_issue season row) in
      Json.obj
        (("valid", Json.bool valid)
        :: List.filter
             (fun (key, _) -> not (List.mem key private_fields))
             (Json.fields row)))
    rows

let hide_listing_id bid =
  Json.obj (List.remove_assoc "listingId" (Json.fields bid))

let candidates db season _req =
  let+ players =
    rows db [ "slug"; "name" ]
      {sql|SELECT p.slug,p.name FROM Player p
      WHERE NOT EXISTS (SELECT 1 FROM RosterSpot WHERE playerId=p.id)
        AND NOT EXISTS (SELECT 1 FROM PlayerContract WHERE playerId=p.id)
        AND NOT EXISTS (SELECT 1 FROM FreeAgent f WHERE f.playerId=p.id AND f.seasonId=? AND f.status='AVAILABLE'
          AND (? = 0 OR EXISTS (SELECT 1 FROM FreeAgentBid WHERE freeAgentId=f.id)))
        AND NOT EXISTS (SELECT 1 FROM DraftProspect dp WHERE dp.playerId=p.id AND
          NOT EXISTS (SELECT 1 FROM DraftPick WHERE selectedProspectId=dp.id))
      ORDER BY p.name COLLATE NOCASE,p.id|sql}
      [ int season.League.id; bool (season.phase = Offseason) ]
  in
  Json.obj [ ("players", Json.list players) ]

let read db season =
  let* agents = Catalog.free_agents db season in
  let* bids = bids db season "1 ORDER BY b.id" [] in
  let+ rounds =
    rows ~json:[ "attemptsUsed" ] db
      [ "id"; "bidRound"; "attemptsUsed" ]
      {sql|SELECT f.id,f.bidRound,(SELECT json_group_object(team,used) FROM (
      SELECT t.abbreviation AS team,MAX(b.attempt) AS used FROM FreeAgentBid b JOIN Team t ON t.id=b.teamId
      WHERE b.freeAgentId=f.id GROUP BY t.id)) AS attemptsUsed FROM FreeAgent f WHERE seasonId=?|sql}
      [ int season.League.id ]
  in
  let rounds = List.map (fun row -> (League.integer "id" row, row)) rounds in
  let by_listing = Hashtbl.create (List.length agents) in
  List.iter
    (fun bid ->
      let listing = League.integer "listingId" bid in
      let current =
        Hashtbl.find_opt by_listing listing |> Option.value ~default:[]
      in
      Hashtbl.replace by_listing listing (hide_listing_id bid :: current))
    bids;
  let agents =
    List.map
      (fun agent ->
        let bids =
          Hashtbl.find_opt by_listing (League.integer "id" agent)
          |> Option.value ~default:[]
        in
        let round = List.assoc (League.integer "id" agent) rounds in
        Json.extend agent
          [
            ("bidRound", Json.get "bidRound" round);
            ("attemptsUsed", Json.get "attemptsUsed" round);
            ("bids", Json.list (List.rev bids));
          ])
      agents
  in
  Json.obj
    [
      ("seasonYear", Json.int season.League.year);
      ("freeAgents", Json.list agents);
    ]

let listing db season id =
  let+ agents = Catalog.free_agents ~id db season in
  resource "That free-agent listing does not exist." agents

let demand_free_agency season =
  if not (bidding_open season) then
    Error.conflict ~code:"INVALID_PHASE" "Free-agent negotiations are closed."

let player_for_open_listing data =
  if League.string "status" data <> "AVAILABLE" then
    Error.conflict "This listing is closed.";
  let player = Json.get "player" data in
  if Json.get "team" player <> Json.null then
    Error.conflict "The player already has a team.";
  League.integer "id" player

let withdraw_bids db id = Bids.withdraw db (Bids.Listing id)
let expire_bids db season = Bids.withdraw db (Bids.Season season.League.id)

let ensure_listing db season ~player_id ~teams ~notes =
  let* old =
    maybe db [ "id" ]
      "SELECT id FROM FreeAgent WHERE seasonId = ? AND playerId = ?"
      [ int season.League.id; int player_id ]
  in
  let* listing_id =
    match old with
    | Some row ->
        let id = League.integer "id" row in
        let* () =
          exec db
            "UPDATE FreeAgent SET status='AVAILABLE', notes=?, \
             bidRound=bidRound+1 WHERE id=?"
            [ option text notes; int id ]
        in
        let* () =
          exec db "DELETE FROM FreeAgentAllowedTeam WHERE freeAgentId = ?"
            [ int id ]
        in
        let+ () = withdraw_bids db id in
        id
    | None ->
        let* () =
          exec db
            "INSERT INTO FreeAgent(seasonId,playerId,status,notes) VALUES \
             (?,?,'AVAILABLE',?)"
            [ int season.id; int player_id; option text notes ]
        in
        id db
  in
  let+ () =
    Lwt_list.iter_s
      (fun team_id ->
        exec db
          "INSERT INTO FreeAgentAllowedTeam(freeAgentId,teamId) VALUES (?,?)"
          [ int listing_id; int team_id ])
      teams
  in
  listing_id

let list_player db season _req body =
  if season.League.phase <> Offseason then demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true
      [ "playerSlug"; "allowedTeams"; "notes" ]
      "body" body
  in
  let slug = Input.require "playerSlug" Input.slug_field body in
  let teams =
    Input.optional "allowedTeams" (Input.an_array ~max:32 Input.team_field) body
    |> Option.value ~default:[]
    |> Input.unique "allowedTeams"
  in
  let notes = Input.optional "notes" Input.note body in
  let* card =
    Error.body_reference "playerSlug" (fun () -> Catalog.player db slug)
  in
  let player_id = League.integer "id" card in
  let* contract = Catalog.contract db player_id in
  if
    Json.get "team" card <> Json.null
    || League.boolean "prospect" card
    || Option.is_some contract
  then
    Error.conflict
      "Only an unrostered player without a contract outside the prospect pool \
       can be listed.";
  let* already =
    scalar_int db
      "SELECT COUNT(*) AS value FROM FreeAgent WHERE seasonId=? AND playerId=? \
       AND status='AVAILABLE'"
      [ int season.id; int player_id ]
  in
  let* before =
    if already = 0 then Lwt.return_none
    else (
      if season.phase <> Offseason then
        Error.conflict "This player already has an open listing.";
      let* listing_id =
        scalar_int db
          "SELECT id AS value FROM FreeAgent WHERE seasonId=? AND playerId=?"
          [ int season.id; int player_id ]
      in
      let* bid_count =
        scalar_int db
          "SELECT COUNT(*) AS value FROM FreeAgentBid WHERE freeAgentId=?"
          [ int listing_id ]
      in
      if bid_count <> 0 then
        Error.conflict "A bid has already been placed on this listing.";
      let+ previous = listing db season listing_id in
      Some previous)
  in
  let* team_ids =
    Lwt_list.map_s
      (fun team ->
        Error.body_reference "allowedTeams" (fun () -> League.team_id db team))
      teams
  in
  let* listing_id =
    ensure_listing db season ~player_id ~teams:team_ids ~notes
  in
  let+ result = listing db season listing_id in
  if before = Some result then Error.conflict "The listing is unchanged.";
  Office.change ?before ~kind:Free_agent_listed ~public:true ~player:player_id
    ~after:result
    ~summary:(League.string "name" card ^ " entered free agency.")
    result

let check_round body round =
  if Input.require "expectedBidRound" Input.positive_int_field body <> round
  then Error.conflict "This listing has reopened. Review the current round."

let submit_bid db season req body =
  demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true
      [ "team"; "salaryCost"; "notes"; "expectedBidRound" ]
      "body" body
  in
  let listing_id = Input.param_id req in
  let team = Input.require "team" Input.team_field body in
  let salary =
    Input.require "salaryCost"
      (Input.int_field ?min:None ~max:season.League.max_salary)
      body
  in
  let notes = Input.optional "notes" Input.note body in
  let* team_id =
    Error.body_reference "team" (fun () -> League.team_id db team)
  in
  let* proposal =
    bid_rows ~proposed:(listing_id, team_id, salary) db season "1" []
  in
  let row = resource "That free-agent listing does not exist." proposal in
  let round = League.integer "bidRound" row in
  check_round body round;
  (match bid_issue season row with
  | None -> ()
  | Some Phase ->
      Error.conflict ~code:"INVALID_PHASE" "Free-agent negotiations are closed."
  | Some Closed -> Error.conflict "This listing is closed."
  | Some Rostered -> Error.conflict "The player already has a team."
  | Some Contracted ->
      Error.conflict ~code:"BID_UNAVAILABLE"
        "The player already has a contract."
  | Some Restricted ->
      Error.conflict "This team is ineligible to bid on this player."
  | Some (Capacity issue) -> League.reject_capacity ~abbr:team issue);
  let player_id = League.integer "playerId" row in
  let* attempt =
    scalar_int db
      "SELECT COALESCE(MAX(attempt),0)+1 AS value FROM FreeAgentBid WHERE \
       freeAgentId=? AND teamId=?"
      [ int listing_id; int team_id ]
  in
  if attempt > 2 then
    Error.conflict ~code:"BID_LIMIT"
      ~details:Json.(obj [ ("field", string "team") ])
      "This team already used both bids for this player.";
  let* previous =
    maybe db [ "id"; "outbid" ]
      {sql|
      SELECT b.id, EXISTS(SELECT 1 FROM FreeAgentBid rival WHERE rival.freeAgentId=b.freeAgentId
        AND rival.bidRound=b.bidRound AND rival.teamId<>b.teamId AND rival.status='PENDING'
        AND rival.salaryCost>b.salaryCost) AS outbid
      FROM FreeAgentBid b WHERE b.freeAgentId=? AND b.teamId=? AND b.bidRound=? AND b.status='PENDING'
    |sql}
      [ int listing_id; int team_id; int round ]
  in
  let* () =
    match previous with
    | None -> Lwt.return_unit
    | Some bid ->
        if League.integer "outbid" bid = 0 then
          Error.conflict ~code:"BID_UNAVAILABLE"
            "A higher competing offer is required before a rebid.";
        exec db
          ("UPDATE FreeAgentBid SET status='WITHDRAWN',decidedAt=" ^ now
         ^ " WHERE id=?")
          [ int (League.integer "id" bid) ]
  in
  let* () =
    exec db
      ("INSERT INTO \
        FreeAgentBid(freeAgentId,teamId,attempt,salaryCost,notes,createdAt,bidRound) \
        SELECT id,?,?,?,?," ^ now ^ ",bidRound FROM FreeAgent WHERE id=?")
      [
        int team_id; int attempt; int salary; option text notes; int listing_id;
      ]
  in
  let* bid_id = id db in
  let+ rows = bids db season "b.id=?" [ int bid_id ] in
  let result = exactly_one "Read submitted bid" rows |> hide_listing_id in
  Office.change ~kind:Free_agent_bid ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~after:result
    ~summary:(team ^ " submitted a free-agent bid.")
    result

let decision db season req body =
  demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true [ "bidId"; "reason" ] "body" body
  in
  let listing_id = Input.param_id req in
  let bid_id = Input.require "bidId" Input.positive_int_field body in
  let reason = Input.optional "reason" Input.note body in
  let* before = listing db season listing_id in
  let player_id = player_for_open_listing before in
  let* bid =
    Error.body_reference "bidId" (fun () ->
        let+ matches =
          bids db season "b.id=? AND b.freeAgentId=?"
            [ int bid_id; int listing_id ]
        in
        resource "That bid does not exist on this listing." matches)
  in
  Lwt.return (listing_id, player_id, before, bid_id, bid, reason)

let reject db season req body =
  let* _, player_id, _, bid_id, bid, reason = decision db season req body in
  if League.string "status" bid <> "PENDING" then
    Error.conflict ~code:"BID_UNAVAILABLE" "This bid has already been decided.";
  let team = League.string "team" bid in
  let* team_id = League.team_id db team in
  let* () =
    exec db
      ("UPDATE FreeAgentBid SET status='REJECTED', decidedAt=" ^ now
     ^ " WHERE id=?")
      [ int bid_id ]
  in
  let+ rows = bids db season "b.id=?" [ int bid_id ] in
  let result = exactly_one "Read rejected bid" rows |> hide_listing_id in
  let after =
    Json.extend result [ ("reason", Json.option Json.string reason) ]
  in
  Office.change ~kind:Free_agent_bid ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~before:(hide_listing_id bid) ~after
    ~summary:("The Office rejected a free-agent bid from " ^ team ^ ".")
    result

let award db season req body =
  let* listing_id, player_id, before, bid_id, bid, reason =
    decision db season req body
  in
  if not (League.boolean "valid" bid) then
    Error.conflict ~code:"BID_UNAVAILABLE" "This bid can no longer be awarded.";
  let team = League.string "team" bid in
  let* team_id = League.team_id db team in
  let salary = League.integer "salaryCost" bid in
  let* () = League.add_roster db ~team:team_id ~player:player_id in
  let* () = League.add_contract db season ~player:player_id ~salary in
  let* () =
    exec db "UPDATE FreeAgent SET status='SIGNED' WHERE id=?" [ int listing_id ]
  in
  let* () =
    exec db
      ("UPDATE FreeAgentBid SET status=CASE WHEN id=? THEN 'APPROVED' ELSE \
        'REJECTED' END, decidedAt=" ^ now
     ^ " WHERE freeAgentId=? AND bidRound=(SELECT bidRound FROM FreeAgent \
        WHERE id=?) AND status='PENDING'")
      [ int bid_id; int listing_id; int listing_id ]
  in
  let* () = withdraw_bids db listing_id in
  let+ result = listing db season listing_id in
  let player_name = League.string "name" (Json.get "player" result) in
  let after =
    Json.extend result [ ("reason", Json.option Json.string reason) ]
  in
  Office.change ~kind:Free_agent_signed ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~public:true ~before ~after
    ~summary:(League.sentence (team ^ " signed " ^ player_name))
    result

let close db season req body =
  demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true [ "reason"; "expectedBidRound" ] "body" body
  in
  let reason = Input.optional "reason" Input.note body in
  let id = Input.param_id req in
  let* before = listing db season id in
  let player = player_for_open_listing before in
  let* round =
    scalar_int db "SELECT bidRound AS value FROM FreeAgent WHERE id=?"
      [ int id ]
  in
  check_round body round;
  let* () =
    exec db "UPDATE FreeAgent SET status='WITHDRAWN' WHERE id=?" [ int id ]
  in
  let* () = withdraw_bids db id in
  let+ result = listing db season id in
  let after =
    Json.extend result [ ("reason", Json.option Json.string reason) ]
  in
  Office.change ~kind:Free_agent_closed ~player ~before ~after
    ~summary:"Closed a listing without a signing." result

let release db season req body =
  League.demand_roster_move season;
  let body =
    Input.object_ ~allow_actor:true [ "reason"; "fromTeam" ] "body" body
  in
  let reason = Input.require "reason" Input.note body in
  let* card = Catalog.player db (Input.param_slug req) in
  let player_id = League.integer "id" card in
  let team =
    match Json.get "team" card with
    | `String abbr -> abbr
    | _ -> Error.conflict "The player is not on a roster."
  in
  League.check_source body team;
  let* team_id = League.team_id db team in
  let* caps = League.caps ~team:team_id db season in
  let count, _ = List.assoc team_id caps in
  League.require_source_minimum ~allow_offseason_departure:true season count
    team;
  let* () =
    League.ensure_lineup_after_departure db season ~team:team_id ~abbr:team
      ~player:player_id
  in
  let* () =
    exec db "DELETE FROM RosterSpot WHERE playerId=?" [ int player_id ]
  in
  let* () =
    exec db "DELETE FROM PlayerContract WHERE playerId=?" [ int player_id ]
  in
  let* listing_id = ensure_listing db season ~player_id ~teams:[] ~notes:None in
  let+ result = listing db season listing_id in
  let after = Json.extend result [ ("reason", Json.string reason) ] in
  Office.change ~kind:Player_released ~player:player_id ~teams:[ team_id ]
    ~public:true ~before:card ~after
    ~summary:(League.sentence (team ^ " released " ^ League.string "name" card))
    result
