let ( let* ) = Lwt.bind

let startup_error name message =
  Printf.eprintf "%s: %s\n" name message;
  exit 1

let required name =
  match Sys.getenv_opt name with
  | Some value when value <> "" -> value
  | _ -> startup_error name "must be set"

let port () =
  match Sys.getenv_opt "PORT" with
  | None -> 8080
  | Some value -> (
      match int_of_string_opt value with
      | Some port when port >= 1 && port <= 65535 -> port
      | _ -> startup_error "PORT" "must be an integer between 1 and 65535")

let bind_address () =
  let address =
    Sys.getenv_opt "BIND_ADDRESS" |> Option.value ~default:"127.0.0.1"
  in
  let address = if address = "localhost" then "127.0.0.1" else address in
  let loopback =
    try
      let ip = Unix.inet_addr_of_string address |> Unix.string_of_inet_addr in
      ip = "::1" || String.starts_with ~prefix:"127." ip
    with Failure _ -> false
  in
  let has_credentials =
    match Sys.getenv_opt "CREDENTIALS_DIRECTORY" with
    | Some dir -> dir <> ""
    | None -> false
  in
  (if not (loopback || has_credentials) then
     match Sys.getenv_opt "ADMIN_TOKEN" |> Option.map String.trim with
     | Some token when token <> "" && token <> "dev" -> ()
     | _ ->
         startup_error "BIND_ADDRESS"
           "a non-loopback listener requires an explicit ADMIN_TOKEN other \
            than dev");
  address

let database_uri path =
  let path = Uri.pct_encode ~component:`Path path in
  Uri.make ~scheme:"sqlite3" ~path
    ~query:[ ("busy_timeout", [ "5000" ]); ("create", [ "false" ]) ]
    ()
  |> Uri.to_string

let migrate ~db_path ~migrations_dir =
  match Migrate.run ~db_path ~migrations_dir with
  | { applied_names = []; head } ->
      Dream.log "SQLite %s is up to date at %s" db_path head
  | { applied_names; _ } ->
      List.iter (Dream.log "Applied the migration %s") applied_names
  | exception Migrate.Error message ->
      startup_error "Cannot migrate the database" message

let static_root () =
  match Sys.getenv_opt "STATIC_DIR" with
  | None | Some "" -> None
  | Some dir -> (
      let validate () =
        let root = Unix.realpath dir in
        if (Unix.stat root).st_kind <> Unix.S_DIR then
          startup_error "STATIC_DIR" (dir ^ " is not a directory");
        let index = Filename.concat root "index.html" in
        if (Unix.stat index).st_kind <> Unix.S_REG then
          startup_error "STATIC_DIR" (index ^ " is not a regular file");
        Unix.access index [ Unix.R_OK ];
        Some root
      in
      match validate () with
      | result -> result
      | exception Unix.Unix_error (error, _, path) ->
          startup_error "STATIC_DIR" (path ^ ": " ^ Unix.error_message error))

let static_file ~head cache dir path _ =
  let file = Filename.concat dir path in
  Lwt.catch
    (fun () ->
      let* fd =
        Lwt_unix.openfile file
          [ Unix.O_RDONLY; Unix.O_NONBLOCK; Unix.O_CLOEXEC ]
          0
      in
      let input = Lwt_io.of_fd ~mode:Lwt_io.Input fd in
      Lwt.catch
        (fun () ->
          let* stat = Lwt_unix.LargeFile.fstat fd in
          if stat.st_kind <> Unix.S_REG then
            let* () = Lwt_io.close input in
            Dream.empty `Not_Found
          else
            let headers =
              ("Content-Length", Int64.to_string stat.st_size)
              :: ("Cache-Control", cache) :: Dream.mime_lookup path
            in
            if head then
              let* () = Lwt_io.close input in
              Dream.empty `OK ~headers
            else
              Dream.stream ~headers (fun stream ->
                  let rec send remaining =
                    if remaining = 0L then Lwt.return_unit
                    else
                      let count = Int64.min remaining 65536L |> Int64.to_int in
                      let* chunk = Lwt_io.read ~count input in
                      if chunk = "" then Lwt.return_unit
                      else
                        let* () = Dream.write stream chunk in
                        send
                          (Int64.sub remaining
                             (Int64.of_int (String.length chunk)))
                  in
                  Lwt.finalize
                    (fun () -> send stat.st_size)
                    (fun () -> Lwt_io.close input)))
        (fun error ->
          let* () = Lwt_io.close input in
          Lwt.fail error))
    (function
      | Unix.Unix_error _ -> Dream.empty `Not_Found | exn -> Lwt.fail exn)

let navigation_paths =
  [
    "/standings";
    "/schedule";
    "/games/:id";
    "/teams";
    "/teams/:abbr";
    "/players";
    "/players/:slug";
    "/leaders";
    "/playoffs";
    "/draft";
    "/free-agents";
    "/transactions";
    "/popularity";
    "/screen";
    "/screen/standings";
    "/screen/bracket";
    "/screen/draft";
    "/screen/results";
    "/screen/popularity";
    "/office";
    "/office/trades";
    "/office/free-agency";
    "/office/expansion";
    "/office/draft";
    "/office/simulate";
    "/office/rosters";
    "/office/tactics";
    "/office/settings";
    "/office/popularity";
    "/office/audit";
  ]

let static_routes =
  match static_root () with
  | None -> []
  | Some root ->
      let index ~head = static_file ~head "no-cache" root "index.html" in
      let files dir cache ~head req =
        let handler = Dream.static ~loader:(static_file ~head cache) dir in
        if not head then handler req
        else (
          Dream.set_method_ req `GET;
          Lwt.finalize
            (fun () -> handler req)
            (fun () ->
              Dream.set_method_ req `HEAD;
              Lwt.return_unit))
      in
      let routes path handler =
        [
          Dream.get path (handler ~head:false);
          Dream.head path (handler ~head:true);
        ]
      in
      routes "/" index
      @ routes "/assets/**"
          (files
             (Filename.concat root "assets")
             "public, max-age=31536000, immutable")
      @ List.concat_map
          (fun path -> routes path index @ routes (path ^ "/") index)
          navigation_paths
      @ routes "/**" (files root "no-cache")

let api_root =
  Dream.any "/api" (fun req ->
      let headers = [ ("Cache-Control", "private, no-store") ] in
      match Dream.method_ req with
      | `HEAD ->
          Dream.empty `Not_Found
            ~headers:(("Content-Type", Dream.application_json) :: headers)
      | _ ->
          Dream.json ~status:`Not_Found ~headers
            {|{"error":{"code":"NOT_FOUND","message":"The API route was not found.","details":null}}|})

let () =
  let port = port () in
  let address = bind_address () in
  let path = required "DB_PATH" in
  let db_path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let migrations_dir = required "MIGRATIONS_DIR" in
  let routes = (api_root :: League_api.routes ~db_path) @ static_routes in
  migrate ~db_path ~migrations_dir;
  Dream.run ~interface:address ~port
  @@ (if Sys.getenv_opt "REQUEST_LOG" = Some "0" then Fun.id else Dream.logger)
  @@ Dream.sql_pool ~size:4 (database_uri db_path)
  @@ Dream.router routes
