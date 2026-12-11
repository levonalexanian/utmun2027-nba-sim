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
    "valid";
  ]

let bids db season where args =
  rows ~booleans:[ "valid" ] db bid_fields
    ({sql|
      WITH payroll AS (
        SELECT r.teamId, COUNT(*) AS rosterCount, COALESCE(SUM(c.salaryCost), 0) AS spent
        FROM RosterSpot r LEFT JOIN PlayerContract c ON c.playerId = r.playerId
          AND c.startSeasonYear <= ? AND (c.endSeasonYear IS NULL OR c.endSeasonYear >= ?) GROUP BY r.teamId
      )
      SELECT b.id, b.freeAgentId AS listingId, t.abbreviation AS team, b.attempt, b.salaryCost,
        b.status, b.notes,
    |sql}
   ^ timestamp "b.createdAt" ^ " AS createdAt, " ^ timestamp "b.decidedAt"
   ^ " AS decidedAt, "
   ^ {sql|
        (? - COALESCE(pay.spent,0) - CASE WHEN b.status = 'APPROVED' AND r.teamId = b.teamId THEN 0
              ELSE b.salaryCost END) AS capRoomAfter,
        (b.status = 'PENDING' AND fa.status = 'AVAILABLE' AND r.playerId IS NULL
         AND b.salaryCost <= ? AND COALESCE(pay.rosterCount,0) < ?
         AND COALESCE(pay.spent,0) + b.salaryCost <= ?
         AND (NOT EXISTS (SELECT 1 FROM FreeAgentAllowedTeam allowed WHERE allowed.freeAgentId = fa.id)
              OR EXISTS (SELECT 1 FROM FreeAgentAllowedTeam allowed WHERE allowed.freeAgentId = fa.id AND allowed.teamId = b.teamId))
        ) AS valid
      FROM FreeAgentBid b JOIN FreeAgent fa ON b.freeAgentId=fa.id
      JOIN Team t ON b.teamId = t.id LEFT JOIN payroll pay ON pay.teamId = t.id
      LEFT JOIN RosterSpot r ON r.playerId = fa.playerId WHERE fa.seasonId = ? AND b.bidRound = fa.bidRound AND
    |sql}
   ^ where)
    ([
       int season.League.year;
       int season.year;
       int season.salary_cap;
       int season.max_salary;
       int season.roster_max;
       int season.salary_cap;
       int season.id;
     ]
    @ args)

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
  single agents

let demand_free_agency season =
  League.demand_phase season [ Free_agency; Offseason; Regular_season ];
  if season.League.phase = Regular_season && season.deadline then
    Error.conflict "The regular-season roster deadline has passed."

let eligible db id team_id =
  let+ allowed =
    scalar_int db
      {sql|SELECT NOT EXISTS (SELECT 1 FROM FreeAgentAllowedTeam WHERE freeAgentId = ?)
            OR EXISTS (SELECT 1 FROM FreeAgentAllowedTeam WHERE freeAgentId = ? AND teamId = ?) AS value|sql}
      [ int id; int id; int team_id ]
  in
  if allowed <> 1 then
    Error.conflict "This team is ineligible to bid on this player."

let player_for_open_listing data =
  if League.string "status" data <> "AVAILABLE" then
    Error.conflict "This listing is closed.";
  let player = Json.get "player" data in
  if Json.get "team" player <> Json.null then
    Error.conflict "The player already has a team.";
  League.integer "id" player

let ensure_listing db season ~player_id ~teams ~notes =
  let* old =
    maybe db [ "id"; "status" ]
      "SELECT id, status FROM FreeAgent WHERE seasonId = ? AND playerId = ?"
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
        let+ () =
          exec db
            ("UPDATE FreeAgentBid SET status='WITHDRAWN', decidedAt=" ^ now
           ^ " WHERE freeAgentId=? AND status='PENDING'")
            [ int id ]
        in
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
    |> Input.default []
    |> Input.unique "allowedTeams"
  in
  let notes = Input.optional "notes" Input.note body in
  let* card =
    Error.body_reference "playerSlug" (fun () -> Catalog.player db slug)
  in
  let player_id = League.integer "id" card in
  if Json.get "team" card <> Json.null || League.boolean "prospect" card then
    Error.conflict
      "Only an unrostered player outside the prospect pool can be listed.";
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
  let* item = listing db season listing_id in
  let player_id = player_for_open_listing item in
  let* team_id =
    Error.body_reference "team" (fun () -> League.team_id db team)
  in
  let* () = eligible db listing_id team_id in
  let* caps = League.caps db season in
  League.room season (List.assoc team_id caps) ~salary ~abbr:team;
  let* attempt =
    scalar_int db
      {sql|SELECT COALESCE(MAX(b.attempt),0)+1 AS value FROM FreeAgentBid b
       JOIN FreeAgent fa ON fa.id=b.freeAgentId AND fa.bidRound=b.bidRound
       WHERE b.freeAgentId=? AND b.teamId=?|sql}
      [ int listing_id; int team_id ]
  in
  if attempt > 2 then
    Error.conflict "This team already used both bids for this player.";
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
  let result = single rows |> hide_listing_id in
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
        one db
          [ "teamId"; "team"; "salaryCost"; "status" ]
          {sql|SELECT b.teamId, t.abbreviation AS team,b.salaryCost,b.status FROM FreeAgentBid b
           JOIN Team t ON t.id=b.teamId JOIN FreeAgent fa ON fa.id=b.freeAgentId
           WHERE b.id=? AND b.freeAgentId=? AND b.bidRound=fa.bidRound|sql}
          [ int bid_id; int listing_id ])
  in
  if League.string "status" bid <> "PENDING" then
    Error.conflict "This bid has already been decided.";
  let team_id = League.integer "teamId" bid
  and team = League.string "team" bid in
  let salary = League.integer "salaryCost" bid in
  let* () = eligible db listing_id team_id in
  let* caps = League.caps db season in
  League.room season (List.assoc team_id caps) ~salary ~abbr:team;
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
  let after = Json.extend result [ ("reason", Json.option Json.string reason) ] in
  Office.change ~kind:"FREE_AGENT_SIGNED" ~player:player_id ~teams:[ team_id ]
    ~bid:bid_id ~public:true ~before ~after
    ~summary:(team ^ " signed " ^ player_name ^ ".")
    result

let close db season req body =
  demand_free_agency season;
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let notes = Input.optional "reason" Input.note body in
  let id = Input.param_id req in
  let* before = listing db season id in
  let player = player_for_open_listing before in
  let* () =
    exec db "UPDATE FreeAgent SET status='WITHDRAWN' WHERE id=?" [ int id ]
  in
  let* () =
    exec db
      ("UPDATE FreeAgentBid SET status='WITHDRAWN', decidedAt=" ^ now
     ^ " WHERE freeAgentId=? AND status='PENDING'")
      [ int id ]
  in
  let+ result = listing db season id in
  let after = Json.extend result [ ("reason", Json.option Json.string notes) ] in
  Office.change ~kind:"FREE_AGENT_CLOSED" ~player ~before ~after
    ~summary:"Closed a listing without a signing." result

let release db season req body =
  League.demand_phase season Team_office.roster_moves;
  if season.League.phase = Regular_season && season.deadline then
    Error.conflict "The regular-season roster deadline has passed.";
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.require "reason" Input.note body in
  let* card = Catalog.player db (Input.param_slug req) in
  let player_id = League.integer "id" card in
  let team =
    match Json.get "team" card with
    | `String abbr -> abbr
    | _ -> Error.conflict "The player is not on a roster."
  in
  let* team_id = League.team_id db team in
  let* caps = League.caps db season in
  let count, _ = List.assoc team_id caps in
  if season.phase = Regular_season && count <= season.roster_min then
    Error.conflict (team ^ " would fall below the roster minimum.");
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
    ~summary:(team ^ " released " ^ League.string "name" card ^ ".")
    result
