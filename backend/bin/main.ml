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
let db_uri = "sqlite3:" ^ db_path
let private_headers = [ ("Cache-Control", "private, no-store") ]

module Q = struct
  open Caqti_request.Infix

  let list_teams =
    Caqti_type.(unit ->* t3 int string int)
      {sql|
        SELECT t.id, t.name,
          (SELECT COUNT(*) FROM "Game" g
           WHERE g.seasonId = s.currentSeasonId AND g.stage = 'REGULAR_SEASON'
             AND g.status = 'FINAL' AND g.revealedAt IS NOT NULL
             AND ((g.homeTeamId = t.id AND g.homeScore > g.awayScore)
               OR (g.awayTeamId = t.id AND g.awayScore > g.homeScore)))
        FROM "Team" t
        LEFT JOIN "LeagueSettings" s ON s.id = 1
        ORDER BY t.name
      |sql}
end

let migrate () =
  match Migrate.run ~db_path ~migrations_dir with
  | [] ->
      Dream.log "SQLite %s is up to date at %s" db_path
        (Migrate.head ~migrations_dir)
  | applied -> List.iter (Dream.log "Applied the migration %s") applied
  | exception Migrate.Error msg ->
      prerr_endline ("Cannot migrate the database: " ^ msg);
      exit 1

let timestamp () =
  let t = Unix.gmtime (Unix.time ()) in
  Printf.sprintf "%04d%02d%02dT%02d%02d%02dZ" (t.tm_year + 1900) (t.tm_mon + 1)
    t.tm_mday t.tm_hour t.tm_min t.tm_sec

let list_teams =
  let cached = ref None in
  let lock = Lwt_mutex.create () in
  let load req =
    match !cached with
    | Some (until, response) when Unix.gettimeofday () < until ->
        Lwt.return response
    | _ ->
        let* teams =
          Dream.sql req (fun (module Db : Caqti_lwt.CONNECTION) ->
              let* r = Db.collect_list Q.list_teams () in
              Caqti_lwt.or_fail r)
        in
        let team (id, name, wins) =
          `Assoc
            [ ("id", `Int id); ("name", `String name); ("wins", `Int wins) ]
        in
        let body = Yojson.Safe.to_string (`List (List.map team teams)) in
        let etag =
          Printf.sprintf "W/\"%s\""
            Digestif.SHA256.(digest_string body |> to_hex)
        in
        let response = (body, etag) in
        cached := Some (Unix.gettimeofday () +. 2., response);
        Lwt.return response
  in
  fun req ->
    let* body, etag = Lwt_mutex.with_lock lock (fun () -> load req) in
    let headers =
      [ ("Cache-Control", "public, max-age=0, s-maxage=5"); ("ETag", etag) ]
    in
    let weak tag =
      let tag = String.trim tag in
      if String.starts_with ~prefix:"W/" tag then
        String.sub tag 2 (String.length tag - 2)
      else tag
    in
    let matches tags =
      String.split_on_char ',' tags
      |> List.exists (fun tag -> weak tag = "*" || weak tag = weak etag)
    in
    if Option.fold ~none:false ~some:matches (Dream.header req "If-None-Match")
    then Dream.empty ~headers `Not_Modified
    else Dream.json ~headers body

let admin_token =
  let read path =
    if Sys.file_exists path then
      Some (In_channel.with_open_bin path In_channel.input_all |> String.trim)
    else Sys.getenv_opt "ADMIN_TOKEN"
  in
  match Sys.getenv_opt "CREDENTIALS_DIRECTORY" with
  | Some dir -> read (Filename.concat dir "admin-token")
  | None -> Sys.getenv_opt "ADMIN_TOKEN"

let invalid_attempts = Array.make 4096 (0, 0)
let hash_seed = Random.State.(make_self_init () |> bits)
let trust_proxy = Sys.getenv_opt "TRUST_CLOUDFLARE" = Some "1"

let invalid_admin req =
  let client = Dream.client req in
  let address =
    match String.rindex_opt client ':' with
    | Some colon -> String.sub client 0 colon
    | None -> client
  in
  let client =
    if trust_proxy && address = "127.0.0.1" then
      Option.value ~default:address (Dream.header req "CF-Connecting-IP")
    else address
  in
  let slot =
    Hashtbl.seeded_hash hash_seed client mod Array.length invalid_attempts
  in
  let now = int_of_float (Unix.gettimeofday ()) in
  let window = now / 10 in
  let previous, count = invalid_attempts.(slot) in
  let count = if window = previous then count else 0 in
  invalid_attempts.(slot) <- (window, min (count + 1) 11);
  if count >= 10 then
    Dream.empty
      ~headers:
        (("Retry-After", string_of_int (10 - (now mod 10))) :: private_headers)
      `Too_Many_Requests
  else Dream.empty ~headers:private_headers `Unauthorized

let dump_active = ref false
let next_dump = ref 0.

let snapshot path =
  let db = Sqlite3.db_open ~mode:`READONLY db_path in
  Fun.protect
    ~finally:(fun () -> ignore (Sqlite3.db_close db))
    (fun () ->
      Sqlite3.busy_timeout db 5000;
      let stmt = Sqlite3.prepare db "VACUUM INTO ?" in
      Fun.protect
        ~finally:(fun () -> ignore (Sqlite3.finalize stmt))
        (fun () ->
          Sqlite3.Rc.check (Sqlite3.bind_text stmt 1 path);
          Sqlite3.Rc.check (Sqlite3.step stmt)))

let dump req =
  match admin_token with
  | None | Some "" -> Dream.empty ~headers:private_headers `Not_Found
  | Some token when Dream.header req "Authorization" <> Some ("Bearer " ^ token)
    ->
      invalid_admin req
  | Some _ when !dump_active || Unix.gettimeofday () < !next_dump ->
      Dream.empty
        ~headers:(("Retry-After", "30") :: private_headers)
        `Too_Many_Requests
  | Some _ ->
      let path = Filename.temp_file "nba-sim-" ".db" in
      let cleanup () =
        dump_active := false;
        (try Sys.remove path with Sys_error _ -> ());
        Lwt.return_unit
      in
      dump_active := true;
      next_dump := Unix.gettimeofday () +. 30.;
      Lwt.catch
        (fun () ->
          let* () = Lwt_preemptive.detach snapshot path in
          let name = Printf.sprintf "nba-sim-%s.db" (timestamp ()) in
          Dream.stream
            ~headers:
              (("Content-Type", "application/vnd.sqlite3")
              :: ( "Content-Disposition",
                   Printf.sprintf "attachment; filename=\"%s\"" name )
              :: private_headers)
            (fun stream ->
              Lwt.finalize
                (fun () ->
                  Lwt_io.with_file ~mode:Lwt_io.Input path (fun file ->
                      let rec send () =
                        let* chunk = Lwt_io.read ~count:65536 file in
                        if chunk = "" then Lwt.return_unit
                        else
                          let* () = Dream.write stream chunk in
                          send ()
                      in
                      send ()))
                cleanup))
        (fun exn ->
          let* () = cleanup () in
          Lwt.fail exn)

let static_routes =
  match Sys.getenv_opt "STATIC_DIR" with
  | Some dir ->
      let cache value handler req =
        let* response = handler req in
        if Dream.status response = `OK then
          Dream.set_header response "Cache-Control" value;
        Lwt.return response
      in
      [
        Dream.get "/"
          (cache "no-cache" (Dream.from_filesystem dir "index.html"));
        Dream.get "/assets/**"
          (cache "public, max-age=31536000, immutable"
             (Dream.static (Filename.concat dir "assets")));
        Dream.get "/api/**" (fun _ ->
            Dream.empty ~headers:private_headers `Not_Found);
        Dream.get "/**" (cache "no-cache" (Dream.static dir));
      ]
  | None -> []

let () =
  migrate ();
  Dream.run
    ~interface:(Option.value ~default:"0.0.0.0" (Sys.getenv_opt "BIND_ADDRESS"))
    ~port:(env_int "PORT" ~default:8080)
  @@ (if Sys.getenv_opt "REQUEST_LOG" = Some "0" then Fun.id else Dream.logger)
  @@ Dream.sql_pool ~size:1 db_uri
  @@ Dream.router
       ([
          Dream.get "/api/health" (fun _ ->
              Dream.json ~headers:private_headers {|{"status":"ok"}|});
          Dream.get "/api/teams" list_teams;
          Dream.get "/api/admin/dump" dump;
        ]
       @ static_routes)
