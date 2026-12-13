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

let bind_address port =
  let address =
    Sys.getenv_opt "BIND_ADDRESS" |> Option.value ~default:"127.0.0.1"
  in
  let host = if address = "localhost" then "127.0.0.1" else address in
  match
    Unix.getaddrinfo host (string_of_int port)
      [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
  with
  | { ai_addr = Unix.ADDR_INET (ip, _); _ } :: _ -> Unix.string_of_inet_addr ip
  | _ -> startup_error "BIND_ADDRESS" "cannot resolve a TCP listener address"
  | exception Unix.Unix_error (error, _, _) ->
      startup_error "BIND_ADDRESS" (Unix.error_message error)

let migrate ~db_path ~migrations_dir =
  match
    Migrate.run_with_journal_hook ~db_path ~migrations_dir
      ~on_journal_busy:(fun () ->
        Dream.log "SQLite journal mode is locked; retrying")
  with
  | { applied_names = []; head } ->
      Dream.log "SQLite %s is up to date at %s" db_path head
  | { applied_names; _ } ->
      List.iter (Dream.log "Applied the migration %s") applied_names
  | exception Migrate.Error message ->
      startup_error "Cannot migrate the database" message

let rec canonical_path path =
  match Unix.realpath path with
  | path -> path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> (
      let parent = canonical_path (Filename.dirname path) in
      match Filename.basename path with
      | "." -> parent
      | ".." -> Filename.dirname parent
      | name -> Filename.concat parent name)

let static_root db_path =
  match Sys.getenv_opt "STATIC_DIR" with
  | None | Some "" -> None
  | Some dir -> (
      let validate () =
        let root = Unix.realpath dir in
        if (Unix.stat root).st_kind <> Unix.S_DIR then
          startup_error "STATIC_DIR" (dir ^ " is not a directory");
        let index = Filename.concat root "index.html" in
        if (Unix.lstat index).st_kind <> Unix.S_REG then
          startup_error "STATIC_DIR" (index ^ " is not a regular file");
        Unix.access index [ Unix.R_OK ];
        let contains parent child =
          parent = child
          || String.starts_with ~prefix:(Filename.concat parent "") child
        in
        let reject_overlap name path =
          let path = canonical_path path in
          if contains root path || contains path root then
            startup_error "STATIC_DIR" ("overlaps " ^ name)
        in
        reject_overlap "DB_PATH" db_path;
        let snapshots =
          Sys.getenv_opt "SNAPSHOT_DIR"
          |> Option.value
               ~default:
                 (Filename.concat (Filename.dirname db_path) ".nba-snapshots")
        in
        reject_overlap "SNAPSHOT_DIR" snapshots;
        (match Sys.getenv_opt "CREDENTIALS_DIRECTORY" with
        | None | Some "" -> ()
        | Some path -> reject_overlap "CREDENTIALS_DIRECTORY" path);
        let files = Hashtbl.create 64 in
        let rec visit parts directory =
          Sys.readdir directory
          |> Array.iter (fun name ->
              let path = Filename.concat directory name in
              let parts = name :: parts in
              let stat = Unix.lstat path in
              match stat.st_kind with
              | Unix.S_DIR -> visit parts path
              | Unix.S_REG when stat.st_nlink = 1 ->
                  Hashtbl.add files (List.rev parts) (stat.st_dev, stat.st_ino)
              | _ ->
                  startup_error "STATIC_DIR"
                    ("expected an unlinked regular file or directory: " ^ path))
        in
        visit [] root;
        Some (Unix.openfile root [ Unix.O_RDONLY; Unix.O_CLOEXEC ] 0, files)
      in
      match validate () with
      | result -> result
      | exception Sys_error message -> startup_error "STATIC_DIR" message
      | exception Unix.Unix_error (error, _, path) ->
          startup_error "STATIC_DIR" (path ^ ": " ^ Unix.error_message error))

external open_component : Unix.file_descr -> string -> bool -> Unix.file_descr
  = "nba_static_open"

let rec open_static dir = function
  | [] -> invalid_arg "empty static path"
  | [ name ] -> open_component dir name false
  | name :: rest ->
      let child = open_component dir name true in
      Fun.protect
        ~finally:(fun () -> Unix.close child)
        (fun () -> open_static child rest)

let static_error = function
  | Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
      Dream.empty `Not_Found
  | Unix.Unix_error (error, _, _) as exn -> (
      Dream.error (fun log ->
          log "Static file failed: %s" (Printexc.to_string exn));
      match error with
      | Unix.EACCES | Unix.EPERM | Unix.ELOOP -> Dream.empty `Forbidden
      | _ -> Dream.empty `Internal_Server_Error)
  | exn -> Lwt.fail exn

let stream_file input size headers =
  Dream.stream ~headers (fun stream ->
      let rec send remaining =
        if remaining = 0L then Lwt.return_unit
        else
          let count = Int64.min remaining 65536L |> Int64.to_int in
          let* chunk = Lwt_io.read ~count input in
          if chunk = "" then Lwt.fail End_of_file
          else
            let* () = Dream.write stream chunk in
            send (Int64.sub remaining (Int64.of_int (String.length chunk)))
      in
      Lwt.finalize (fun () -> send size) (fun () -> Lwt_io.close input))

let static_headers path (stat : Unix.LargeFile.stats) =
  let cache =
    if String.starts_with ~prefix:"assets/" path then
      "public, max-age=31536000, immutable"
    else "no-cache"
  in
  let tag =
    Printf.sprintf {|"%x-%x-%Lx-%.9f-%.9f"|} stat.st_dev stat.st_ino
      stat.st_size stat.st_mtime stat.st_ctime
  in
  let policy =
    "default-src 'self'; frame-ancestors 'none'; base-uri 'none'; object-src \
     'none'; form-action 'self'"
  in
  let headers =
    ("Cache-Control", cache)
    :: ("ETag", "W/" ^ tag)
    :: ("Content-Security-Policy", policy)
    :: ("X-Content-Type-Options", "nosniff")
    :: Dream.mime_lookup path
  in
  (tag, headers)

let unchanged req tag =
  Dream.headers req "If-None-Match"
  |> List.exists (fun header ->
      String.split_on_char ',' header
      |> List.exists (fun value ->
          let value = String.trim value in
          value = "*" || value = tag || value = "W/" ^ tag))

let static_file (root, files) parts req =
  match Hashtbl.find_opt files parts with
  | None -> Dream.empty `Not_Found
  | Some identity ->
      Lwt.catch
        (fun () ->
          let* raw = Lwt_preemptive.detach (open_static root) parts in
          let fd = Lwt_unix.of_unix_file_descr ~blocking:true raw in
          let input = Lwt_io.of_fd ~mode:Lwt_io.Input fd in
          let empty ?headers status =
            let* () = Lwt_io.close input in
            Dream.empty ?headers status
          in
          Lwt.catch
            (fun () ->
              let* stat = Lwt_unix.LargeFile.fstat fd in
              if
                stat.st_kind <> Unix.S_REG || stat.st_nlink <> 1
                || (stat.st_dev, stat.st_ino) <> identity
              then empty `Forbidden
              else
                let path = String.concat "/" parts in
                let tag, headers = static_headers path stat in
                if unchanged req tag then empty ~headers `Not_Modified
                else
                  let headers =
                    ("Content-Length", Int64.to_string stat.st_size) :: headers
                  in
                  if Dream.method_ req = `HEAD then empty ~headers `OK
                  else stream_file input stat.st_size headers)
            (fun error ->
              let* () = Lwt_io.close input in
              Lwt.fail error))
        static_error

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
  |> List.map Dream.from_path

let navigation_path parts =
  let rec canonical pattern parts =
    match (pattern, parts) with
    | [], ([] | [ "" ]) -> Some parts
    | segment :: pattern, value :: rest when value <> "" ->
        let prepend name =
          Option.map (List.cons name) (canonical pattern rest)
        in
        if String.starts_with ~prefix:":" segment then prepend value
        else if String.lowercase_ascii value = segment then prepend segment
        else None
    | _ -> None
  in
  List.find_map (fun pattern -> canonical pattern parts) navigation_paths

let static_routes db_path =
  match static_root db_path with
  | None -> []
  | Some root ->
      let index = static_file root [ "index.html" ] in
      let serve req =
        let path, query = Dream.split_target (Dream.target req) in
        let parts = Dream.from_path path in
        match navigation_path parts with
        | None -> static_file root parts req
        | Some canonical when canonical = parts -> index req
        | Some canonical ->
            let suffix = if query = "" then "" else "?" ^ query in
            Dream.redirect ~code:308 req
              (Dream.to_path ~international:false canonical ^ suffix)
      in
      [
        Dream.get "/" index;
        Dream.head "/" index;
        Dream.get "/**" serve;
        Dream.head "/**" serve;
      ]

let db_path () =
  let path = required "DB_PATH" in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let serve () =
  let port = port () in
  let address = bind_address port in
  let auth =
    match League_api.auth ~bind_address:address with
    | auth -> auth
    | exception Failure message ->
        startup_error "League Office authentication" message
  in
  let db_path = db_path () in
  let migrations_dir = required "MIGRATIONS_DIR" in
  let routes =
    match League_api.routes ~auth ~db_path ~migrations_dir with
    | routes -> routes @ static_routes db_path
    | exception Failure message ->
        startup_error "League Office configuration" message
  in
  migrate ~db_path ~migrations_dir;
  Dream.run ~interface:address ~port
  @@ (if Sys.getenv_opt "REQUEST_LOG" = Some "0" then Fun.id else Dream.logger)
  @@ Dream.router routes

let migrate_status () =
  match
    Migrate.status ~db_path:(db_path ())
      ~migrations_dir:(required "MIGRATIONS_DIR")
  with
  | { applied; pending = [] } ->
      Printf.printf "Up to date with %d applied migrations.\n"
        (List.length applied)
  | { pending; _ } ->
      List.iter (Printf.printf "Pending: %s\n") pending;
      exit 1
  | exception Migrate.Error message ->
      startup_error "Cannot read the migration history" message

let () =
  match List.tl (Array.to_list Sys.argv) with
  | [] -> serve ()
  | [ "migrate" ] -> (
      let db_path = db_path () in
      migrate ~db_path ~migrations_dir:(required "MIGRATIONS_DIR");
      try Migrate.use_rollback_journal ~db_path
      with Migrate.Error message ->
        startup_error "Cannot migrate the database" message)
  | [ "migrate-status" ] -> migrate_status ()
  | _ ->
      prerr_endline "Usage: nba-sim [migrate | migrate-status]";
      exit 2
