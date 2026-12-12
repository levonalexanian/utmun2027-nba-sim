open Db

type auth = Http.auth

let auth = Http.auth

let public_routes cache =
  let memo_standings = Http.memoize cache and totals = Http.memoize cache in
  let standings db req =
    memo_standings req (Input.year req) (fun () -> Standings.standings db req)
  in
  let names = ref None in
  let get path query handler =
    ("/api" ^ path, `GET, query, Http.public cache handler)
  in
  [
    ( "/api/health",
      `GET,
      [],
      fun _ -> Http.json (Json.obj [ ("status", Json.string "ok") ]) );
    get "/status" [] (fun db _ ->
        let+ season = League.current db in
        League.status season);
    get "/standings" [ "season" ] standings;
    get "/schedule"
      [ "season"; "day"; "team"; "stage"; "limit"; "offset" ]
      Games.schedule;
    get "/games/:id" [] (fun db req -> Games.box db (Input.param_id req));
    get "/teams" [] (fun db _ ->
        let* _ = League.current db in
        let+ teams = Standings.teams db in
        Json.obj [ ("teams", Json.list teams) ]);
    get "/teams/:team" [] (Feed.team_page standings);
    get "/players" [ "q"; "team"; "position"; "pool"; "limit"; "offset" ]
      (fun db req ->
        let* _ = League.current db in
        Catalog.players names db req);
    get "/players/:slug" [ "season" ] Catalog.profile;
    get "/leaders" [ "season"; "stat"; "limit" ] (Catalog.leaders totals);
    get "/playoffs" [ "season" ] Games.playoffs;
    get "/draft" [ "season"; "year" ] (fun db req ->
        Catalog.draft db (Input.draft_year req));
    get "/free-agents" [ "season" ] (fun db req ->
        let* season = League.find_season db (Input.year req) in
        let+ agents = Catalog.free_agents db season in
        Json.obj
          [
            ("seasonYear", Json.int season.year);
            ("maxIndividualSalary", Json.int season.max_salary);
            ("freeAgents", Json.list agents);
          ]);
    get "/transactions"
      [ "season"; "team"; "kind"; "limit"; "offset" ]
      Feed.public;
    get "/popularity" [ "season"; "limit"; "offset" ] Feed.popularity;
  ]

let admin_routes office =
  let jobs = Simulation.jobs () in
  let register meth path names handler =
    ("/api/admin" ^ path, meth, names, handler)
  in
  let with_season handler db req =
    let* season = League.current db in
    handler db season req
  in
  let read req handler =
    let* value =
      Db.read req (fun db -> transaction db (fun db -> handler db req))
    in
    Http.json value
  in
  let get path names handler =
    register `GET path names (fun req -> read req handler)
  in
  let with_body handler req =
    let* body = Http.body req in
    handler req body
  in
  let post path handler = register `POST path [] (with_body handler) in
  let preview path handler =
    post path (fun req body ->
        read req (with_season (fun db season req -> handler db season req body)))
  in
  let change meth ?status path handler =
    register meth path []
      (with_body (fun req body ->
           Office.change_request ?status office handler req body))
  in
  let create = change `POST ~status:`Created in
  let mutate = change `POST in
  let put = change `PUT in
  let patch = change `PATCH in
  [
    get "/overview" [] (fun db _ -> Office.overview db);
    preview "/simulate/preview" Simulation.preview;
    post "/simulate" (Simulation.launch office jobs);
    register `GET "/simulate/:id" [] (fun req ->
        let* job = Simulation.get jobs req in
        Http.json job);
    post "/simulate/:id/cancel" (fun req body ->
        let* job = Simulation.cancel jobs req body in
        Http.json job);
    get "/playoffs" []
      (with_season (fun db season _ -> Simulation.private_playoffs db season));
    mutate "/playoffs/reveal" Simulation.reveal;
    mutate "/phase/advance" Simulation.advance;
    get "/trades" [ "status"; "limit"; "offset" ] Trades.read;
    get "/trades/:id" [] (fun db req -> Trades.get db (Input.param_id req));
    preview "/trades/validate" Trades.validate_request;
    create "/trades" Trades.submit;
    create "/trades/approve" Trades.approve_new;
    mutate "/trades/:id/approve" Trades.approve;
    mutate "/trades/:id/reject" Trades.reject_trade;
    mutate "/trades/:id/revert" Trades.revert;
    get "/expansion" [] (fun db _ ->
        let* opening =
          Lwt.catch
            (fun () ->
              League.find_season db (Some Engine.Draft_rules.opening_year))
            (function
              | Error.Api error when error.status = `Not_Found ->
                  Error.unavailable "The opening season has not been seeded."
              | error -> Lwt.fail error)
        in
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
    mutate "/draft/reset" Draft_office.reset;
    get "/free-agent-candidates" [] (with_season Free_agency.candidates);
    get "/free-agents" []
      (with_season (fun db season _ -> Free_agency.read db season));
    create "/free-agents" Free_agency.list_player;
    create "/free-agents/:id/bids" Free_agency.submit_bid;
    mutate "/free-agents/:id/reject" Free_agency.reject;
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
    patch "/settings" Team_office.settings;
    mutate "/popularity" Team_office.popularity;
    get "/audit"
      [ "kind"; "team"; "limit"; "offset" ]
      (Feed.audit ~recoverable:(fun file ->
           Option.is_some (Office.recovery_path office file)));
    get "/snapshots" [ "limit"; "offset" ] (Office.snapshots office);
    post "/snapshots" (Office.manual_snapshot office);
    register `GET "/snapshots/:id" [ "limit"; "offset" ] (fun req ->
        let* value = Office.snapshot_info office req in
        Http.json value);
    post "/snapshots/:id/rollback" (fun req body ->
        Office.rollback office req body ~undo:false);
    post "/audit/:id/undo" (fun req body ->
        Office.rollback office req body ~undo:true);
    register `GET "/dump" [] (Download.handler office);
  ]

let routes ~auth ~db_path ~migrations_dir =
  let cache = Http.cache () in
  let rate = Http.public_budget () in
  let office =
    Office.create ~db_path ~migrations_dir ~invalidate:(fun () ->
        Http.invalidate cache)
  in
  let pool = Db.pool db_path in
  let reader = Db.pool ~write:false db_path in
  let office_reader = Db.pool ~write:false db_path in
  let preview_reader = Db.pool ~write:false db_path in
  let definitions = public_routes cache @ admin_routes office in
  let handlers_by_path = Hashtbl.create (List.length definitions) in
  List.iter
    (fun (path, meth, names, handler) ->
      let handlers =
        Hashtbl.find_opt handlers_by_path path |> Option.value ~default:[]
      in
      Hashtbl.replace handlers_by_path path
        ((meth, (names, handler)) :: handlers))
    definitions;
  let segments path =
    String.split_on_char '/' path
    |> List.map (fun segment ->
        (String.starts_with ~prefix:":" segment, segment))
  in
  let protect ~admin http_handler =
    Http.without_head_body
      (Http.handle_error (fun req ->
           if admin then Http.authorize auth req
           else Http.limit rate (Http.client req);
           Http.check_target req;
           http_handler req))
  in
  let known_paths =
    Hashtbl.to_seq handlers_by_path
    |> List.of_seq
    |> List.sort (fun (a, _) (b, _) -> compare (segments a) (segments b))
    |> List.map (fun (path, handlers) ->
        let allow =
          List.map (fun (meth, _) -> Dream.method_to_string meth) handlers
          |> List.sort_uniq String.compare
          |> String.concat ", "
        in
        let admin = String.starts_with ~prefix:"/api/admin/" path in
        Dream.any path
          (protect ~admin (fun req ->
               match List.assoc_opt (Dream.method_ req) handlers with
               | Some (names, handler) ->
                   Http.validate_queries req names;
                   Dream.set_field req Db.request_pool pool;
                   Dream.set_field req Db.reader_pool
                     (if path = "/api/admin/snapshots/:id" then preview_reader
                      else if admin then office_reader
                      else reader);
                   handler req
               | None ->
                   Error.raise
                     ~headers:[ ("Allow", allow) ]
                     `Method_Not_Allowed "METHOD_NOT_ALLOWED"
                     "This method is unavailable for the API route.")))
  in
  let missing ~admin =
    protect ~admin (fun _ -> Error.not_found "The API route was not found.")
  in
  known_paths
  @ [
      Dream.any "/api/admin" (missing ~admin:true);
      Dream.any "/api/admin/**" (missing ~admin:true);
      Dream.any "/api" (missing ~admin:false);
      Dream.any "/api/**" (missing ~admin:false);
    ]
