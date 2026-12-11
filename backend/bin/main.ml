let ( let* ) = Lwt.bind

let env_int name ~default =
  match Sys.getenv_opt name with
  | Some v -> ( try int_of_string v with Failure _ -> default)
  | None -> default

let required name =
  match Sys.getenv_opt name with
  | Some v when v <> "" -> v
  | _ -> failwith (name ^ " must be set")

let db_path = required "DB_PATH"
let migrations_dir = required "MIGRATIONS_DIR"
let db_uri = "sqlite3:" ^ db_path ^ "?busy_timeout=5000"

let migrate () =
  match Migrate.run ~db_path ~migrations_dir with
  | { applied_names = []; head } ->
      Dream.log "SQLite %s is up to date at %s" db_path head
  | { applied_names; _ } ->
      List.iter (Dream.log "Applied the migration %s") applied_names
  | exception Migrate.Error msg ->
      prerr_endline ("Cannot migrate the database: " ^ msg);
      exit 1

let static_routes =
  match Sys.getenv_opt "STATIC_DIR" with
  | None -> []
  | Some dir ->
      let cache value handler req =
        let* response = handler req in
        if Dream.status response = `OK then
          Dream.set_header response "Cache-Control" value;
        Lwt.return response
      in
      let index = cache "no-cache" (Dream.from_filesystem dir "index.html") in
      [
        Dream.get "/" index;
        Dream.get "/assets/**"
          (cache "public, max-age=31536000, immutable"
             (Dream.static (Filename.concat dir "assets")));
        Dream.get "/fonts/**"
          (cache "no-cache" (Dream.static (Filename.concat dir "fonts")));
        Dream.get "/**" (fun req ->
            let* response = cache "no-cache" (Dream.static dir) req in
            if Dream.status response = `Not_Found then index req
            else Lwt.return response);
      ]

let () =
  let routes = League_api.routes ~db_path @ static_routes in
  migrate ();
  Dream.run
    ~interface:(Option.value ~default:"0.0.0.0" (Sys.getenv_opt "BIND_ADDRESS"))
    ~port:(env_int "PORT" ~default:8080)
  @@ (if Sys.getenv_opt "REQUEST_LOG" = Some "0" then Fun.id else Dream.logger)
  @@ Dream.sql_pool ~size:4 db_uri
  @@ Dream.router routes
