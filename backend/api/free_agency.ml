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
  | Individual
  | Full
  | Cap

let eligibility_fields = [ "rostered"; "contracted"; "allowed" ]

let private_fields =
  [ "playerId"; "listingStatus"; "rosterCount"; "spent" ] @ eligibility_fields

let bid_issue (season : League.season) row =
  if not (bidding_open season) then Some Phase
  else if
    League.string "listingStatus" row <> "AVAILABLE"
    || League.string "status" row <> "PENDING"
  then Some Closed
  else if League.boolean "rostered" row then Some Rostered
  else if League.boolean "contracted" row then Some Contracted
  else if not (League.boolean "allowed" row) then Some Restricted
  else if League.integer "salaryCost" row > season.max_salary then
    Some Individual
  else if League.integer "rosterCount" row >= season.roster_max then Some Full
  else if League.integer "capRoomAfter" row < 0 then Some Cap
  else None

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
   ^ {sql|(? - pay.spent - CASE WHEN b.status='APPROVED' AND r.teamId=b.teamId THEN 0
          ELSE b.salaryCost END) AS capRoomAfter,
        fa.playerId,fa.status AS listingStatus,pay.rosterCount,pay.spent,
        r.playerId IS NOT NULL AS rostered,
        EXISTS(SELECT 1 FROM PlayerContract c WHERE c.playerId=fa.playerId) AS contracted,|sql}
   ^ eligible_sql ^ " AS allowed FROM " ^ source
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

let read db season =
  let* agents = Catalog.free_agents db season in
  let+ bids = bids db season "1 ORDER BY b.id" [] in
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
        Json.extend agent [ ("bids", Json.list (List.rev bids)) ])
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
  demand_free_agency season;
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
  if already <> 0 then Error.conflict "This player already has an open listing.";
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
  Office.change ~kind:"FREE_AGENT_LISTED" ~public:true ~player:player_id
    ~after:result
    ~summary:(League.string "name" card ^ " entered free agency.")
    result

let submit_bid db season req body =
  demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true
      [ "team"; "salaryCost"; "notes" ]
      "body" body
  in
  let listing_id = Input.param_id req in
  let team = Input.require "team" Input.team_field body in
  let salary =
    Input.require "salaryCost"
      (Input.int_field ~max:season.League.max_salary)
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
  (match bid_issue season row with
  | None -> ()
  | Some Phase -> demand_free_agency season
  | Some Closed -> Error.conflict "This listing is closed."
  | Some Rostered -> Error.conflict "The player already has a team."
  | Some Contracted ->
      Error.conflict ~code:"BID_UNAVAILABLE"
        "The player already has a contract."
  | Some Restricted ->
      Error.conflict "This team is ineligible to bid on this player."
  | Some (Individual | Full | Cap) ->
      League.room season
        (League.integer "rosterCount" row, League.integer "spent" row)
        ~salary ~abbr:team);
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
  Office.change ~kind:"FREE_AGENT_BID" ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~after:result
    ~summary:(team ^ " submitted a free-agent bid.")
    result

let award db season req body =
  demand_free_agency season;
  let body =
    Input.object_ ~allow_actor:true [ "bidId"; "reason" ] "body" body
  in
  let listing_id = Input.param_id req in
  let bid_id = Input.require "bidId" Input.int_field body in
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
     ^ " WHERE freeAgentId=? AND status='PENDING'")
      [ int bid_id; int listing_id ]
  in
  let+ result = listing db season listing_id in
  let player_name = League.string "name" (Json.get "player" result) in
  let after =
    Json.extend result [ ("reason", Json.option Json.string reason) ]
  in
  Office.change ~kind:"FREE_AGENT_SIGNED" ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~public:true ~before ~after
    ~summary:(League.sentence (team ^ " signed " ^ player_name))
    result

let close db season req body =
  demand_free_agency season;
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.optional "reason" Input.note body in
  let id = Input.param_id req in
  let* before = listing db season id in
  let player = player_for_open_listing before in
  let* () =
    exec db "UPDATE FreeAgent SET status='WITHDRAWN' WHERE id=?" [ int id ]
  in
  let* () = withdraw_bids db id in
  let+ result = listing db season id in
  let after =
    Json.extend result [ ("reason", Json.option Json.string reason) ]
  in
  Office.change ~kind:"FREE_AGENT_CLOSED" ~player ~before ~after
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
  Office.change ~kind:"PLAYER_RELEASED" ~player:player_id ~teams:[ team_id ]
    ~public:true ~before:card ~after
    ~summary:(League.sentence (team ^ " released " ^ League.string "name" card))
    result
