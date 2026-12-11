open Db

let public_routes cache =
  let rate = Http.buckets ~limit:600 ~seconds:10 in
  let get path query handler =
    Dream.get ("/api" ^ path)
      (Http.handle_error (Http.public cache rate query handler))
  in
  [
    Dream.get "/api/health"
      (Http.handle_error (fun req ->
           Http.limit rate (Http.client req);
           Http.json (Json.obj [ ("status", Json.string "ok") ])));
    get "/status" [] (fun db _ ->
        let+ season = League.current db in
        League.status season);
    get "/standings" [ "season" ] Standings.standings;
    get "/schedule"
      [ "season"; "day"; "team"; "stage"; "limit"; "offset" ]
      Games.schedule;
    get "/games/:id" [] (fun db req -> Games.box db (Input.param_id req));
    get "/teams" [] (fun db _ ->
        let+ teams = Standings.teams db in
        Json.obj [ ("teams", Json.list teams) ]);
    get "/teams/:team" [] Feed.team_page;
    get "/players"
      [ "q"; "team"; "position"; "pool"; "limit"; "offset" ]
      Catalog.players;
    get "/players/:slug" [ "season" ] Catalog.profile;
    get "/leaders" [ "season"; "stat"; "limit" ] Catalog.leaders;
    get "/playoffs" [ "season" ] Games.playoffs;
    get "/draft" [ "season"; "year" ] (fun db req ->
        let season = Input.year req in
        let year =
          Input.query req "year" (Input.parse_int ~min:2026 ~max:9999 "year")
        in
        if Option.is_some season && Option.is_some year then
          Error.invalid "Supply only one draft season.";
        Catalog.draft db (Option.fold ~none:year ~some:Option.some season));
    get "/free-agents" [ "season" ] (fun db req ->
        let* season = League.find_season db (Input.year req) in
        let+ agents = Catalog.free_agents db season in
        Json.obj
          [
            ("seasonYear", Json.int season.year);
            ("freeAgents", Json.list agents);
          ]);
    get "/transactions"
      [ "season"; "team"; "kind"; "limit"; "offset" ]
      Feed.public;
    get "/popularity" [ "season" ] Feed.popularity;
  ]

let admin_routes office =
  let auth = Http.auth () in
  let jobs = Simulation.jobs () in
  let protect handler =
    Http.handle_error (fun req ->
        Http.authorize auth req;
        handler req)
  in
  let get path names handler =
    Dream.get ("/api/admin" ^ path)
      (protect (fun req ->
           ignore (Http.key req names);
           let* response =
             Dream.sql req (fun db -> transaction db (fun db -> handler db req))
           in
           Http.json response))
  in
  let with_season handler db req =
    let* season = League.current db in
    handler db season req
  in
  let post path handler =
    Dream.post ("/api/admin" ^ path)
      (protect (fun req ->
           ignore (Http.key req []);
           let* body = Http.body req in
           handler req body))
  in
  let preview path handler =
    post path (fun req body ->
        let* result =
          Dream.sql req (fun db ->
              transaction db (fun db ->
                  let* season = League.current db in
                  handler db season req body))
        in
        Http.json result)
  in
  let change route ?status ?snapshot path handler =
    route ("/api/admin" ^ path)
      (protect (fun req ->
           ignore (Http.key req []);
           let* body = Http.body req in
           Office.change_request ?status ?snapshot office handler req body))
  in
  let create = change Dream.post ~status:`Created in
  let mutate = change Dream.post in
  let checkpoint = change Dream.post ~snapshot:true in
  let put = change Dream.put in
  let patch = change Dream.patch in
  [
    get "/overview" [] (fun db _ -> Office.overview db);
    preview "/simulate/preview" Simulation.preview;
    post "/simulate" (Simulation.launch office jobs);
    Dream.get "/api/admin/simulate/:id"
      (protect (fun req -> Http.json (Simulation.get jobs req)));
    post "/simulate/:id/cancel" (fun req body ->
        Http.json (Simulation.cancel jobs req body));
    get "/playoffs" []
      (with_season (fun db season _ -> Simulation.private_playoffs db season));
    mutate "/playoffs/reveal" Simulation.reveal;
    checkpoint "/phase/advance" Simulation.advance;
    get "/trades" [ "status"; "limit"; "offset" ] Trades.read;
    get "/trades/:id" [] (fun db req -> Trades.get db (Input.param_id req));
    preview "/trades/validate" Trades.validate_request;
    create "/trades" Trades.submit;
    mutate "/trades/:id/approve" Trades.approve;
    mutate "/trades/:id/reject" Trades.reject_trade;
    mutate "/trades/:id/revert" Trades.revert;
    get "/expansion" [] (fun db _ ->
        let* opening = League.find_season db (Some 2026) in
        Expansion.read db opening);
    put "/expansion/protections/:team" Expansion.replace_protections;
    mutate "/expansion/lock" Expansion.lock;
    mutate "/expansion/coin-toss" Expansion.toss;
    create "/expansion/picks" Expansion.select;
    mutate "/expansion/picks/undo" Expansion.undo;
    get "/draft" []
      (with_season (fun db season _ -> Draft_office.admin db season));
    mutate "/lottery/run" Draft_office.run_lottery;
    mutate "/lottery/reveal" Draft_office.reveal_lottery;
    put "/draft/order" Draft_office.initial_order;
    patch "/draft/picks/:id" Draft_office.resolve;
    mutate "/draft/picks/:id/select" Draft_office.select;
    mutate "/draft/picks/undo" Draft_office.undo;
    checkpoint "/draft/reset" Draft_office.reset;
    get "/free-agents" []
      (with_season (fun db season _ -> Free_agency.read db season));
    create "/free-agents" Free_agency.list_player;
    create "/free-agents/:id/bids" Free_agency.submit_bid;
    mutate "/free-agents/:id/award" Free_agency.award;
    mutate "/free-agents/:id/close" Free_agency.close;
    mutate "/players/:slug/release" Free_agency.release;
    patch "/teams/:team/roster" Team_office.move_player;
    put "/teams/:team/rotation" Team_office.rotation;
    patch "/players/:slug/contract" Team_office.contract;
    put "/teams/:team/tactics" Team_office.tactics;
    put "/teams/:team/staff/:role" Team_office.staff;
    get "/settings" []
      (with_season (fun _ season _ -> Lwt.return (League.settings season)));
    change Dream.patch ~snapshot:true "/settings" Team_office.settings;
    mutate "/popularity" Team_office.popularity;
    get "/audit" [ "kind"; "team"; "limit"; "offset" ] Feed.audit;
    get "/snapshots" [ "limit"; "offset" ] Office.snapshots;
    post "/snapshots" (Office.manual_snapshot office);
    get "/snapshots/:id" [] (fun db req ->
        Office.snapshot_info db (Input.param_id req));
    Dream.post "/api/admin/snapshots/:id/rollback"
      (protect (fun req -> Office.rollback office req ~undo:false));
    Dream.post "/api/admin/audit/:id/undo"
      (protect (fun req -> Office.rollback office req ~undo:true));
    Dream.get "/api/admin/dump" (protect (Download.handler office));
  ]

let routes ~db_path =
  let cache = Http.cache () in
  let office =
    Office.create ~db_path ~invalidate:(fun () -> Http.invalidate cache)
  in
  public_routes cache @ admin_routes office
  @ [
      Dream.any "/api/**"
        (Http.handle_error (fun _ ->
             Error.not_found "The API route was not found."));
    ]
