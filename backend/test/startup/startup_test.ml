open Lwt.Syntax
open Harness
module Value = Seed.Value

let scratch, executable =
  match Sys.argv with
  | [| _; scratch; executable |] ->
      let absolute path =
        if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
        else path
      in
      (absolute scratch, absolute executable)
  | _ ->
      prerr_endline "Usage: startup_test SCRATCH_DIR EXECUTABLE";
      exit 2

let migrations = Filename.concat (Sys.getcwd ()) "backend/migrations"

let migration_names =
  Sys.readdir migrations |> Array.to_list
  |> List.filter (fun name ->
      Sys.is_directory (Filename.concat migrations name))
  |> List.sort String.compare

let read_file path = In_channel.with_open_bin path In_channel.input_all

let write_file ?(perm = 0o644) path contents =
  Out_channel.with_open_gen [ Open_wronly; Open_creat; Open_trunc; Open_binary ]
    perm path (fun channel -> Out_channel.output_string channel contents)

let opening_data = read_file "backend/seed/00_league.sql"
let token = "startup-fixture-admin-token-for-tests"
let ( / ) = Filename.concat
let set key value = (key, Some value)
let unset key = (key, None)

let rec mkdir_p path =
  if not (Sys.file_exists path) then begin
    mkdir_p (Filename.dirname path);
    Unix.mkdir path 0o755
  end

let rec remove path =
  match Unix.lstat path with
  | { Unix.st_kind = Unix.S_DIR; _ } ->
      Array.iter (fun name -> remove (path / name)) (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let exists path =
  match Unix.lstat path with _ -> true | exception Unix.Unix_error _ -> false

let environment path overrides =
  [
    set "DB_PATH" path;
    set "MIGRATIONS_DIR" migrations;
    set "ADMIN_TOKEN" token;
    set "APP_ENV" "development";
    set "CREDENTIALS_DIRECTORY" "";
    unset "BIND_ADDRESS";
    unset "SNAPSHOT_DIR";
    unset "SNAPSHOT_LIMIT";
    set "REQUEST_LOG" "0";
    set "STATIC_DIR" "";
  ]
  @ overrides

let with_app ?cwd path overrides use =
  let* app = Server.launch ?cwd executable (environment path overrides) in
  Lwt.finalize (fun () -> use app) (fun () -> Lwt.map ignore (Server.stop app))

let database = Database.with_db

let migration_history db =
  Database.query db
    "SELECT migration_name AS name FROM _migrations WHERE rolled_back_at IS \
     NULL ORDER BY migration_name"
  |> List.map (fun row -> Value.text row "name")

let write_migration directory name sql =
  mkdir_p (directory / name);
  write_file (directory / name / "migration.sql") sql

let failed_startup path env pattern =
  let port = Option.join (List.assoc_opt "PORT" env) in
  let* app = Server.spawn ?port executable (environment path env) in
  Lwt.finalize
    (fun () ->
      let* result = Server.wait_for_exit app 5. in
      match result with
      | None -> Expect.fail "Startup timed out: %s" (Server.log app)
      | Some status ->
          let code, _ = Server.status_code status in
          if code <> Some 1 then
            Expect.fail "Expected exit code 1:\n%s" (Server.log app);
          Expect.matching ~what:"startup log" (Expect.regexp pattern)
            (Server.log app);
          Lwt.return_unit)
    (fun () -> Lwt.map ignore (Server.stop app))

let dump_database origin directory =
  let env =
    Server.env_array
      [
        set "MAKEFLAGS" "";
        set "APP_URL" origin;
        set "ADMIN_TOKEN" token;
        set "DUMP_DIR" directory;
      ]
  in
  Lwt_process.with_process_full ~env
    ("make", [| "make"; "--no-print-directory"; "db-dump" |])
    (fun process ->
      let* () = Lwt_io.close process#stdin in
      let* stderr = Lwt_io.read process#stderr
      and* _ = Lwt_io.read process#stdout in
      let* status = process#status in
      Lwt.return (fst (Server.status_code status), stderr))

let test_rejected_migrations () =
  let fixture = scratch / "migration-fixture" in
  let candidate = scratch / "candidate.db" in
  let overrides = [ set "MIGRATIONS_DIR" fixture ] in
  let initial =
    String.concat "\n"
      [
        "CREATE TABLE Parent (id INTEGER PRIMARY KEY);";
        "CREATE TABLE Child (id INTEGER PRIMARY KEY, parent_id INTEGER \
         REFERENCES Parent(id));";
        "CREATE TABLE Events (label TEXT);";
        "CREATE TRIGGER log_child AFTER INSERT ON Child BEGIN";
        "  INSERT INTO Events VALUES ('child; COMMIT;');";
        "END;";
        "INSERT INTO Parent VALUES (1);";
        "INSERT INTO Child VALUES (1, 1);";
      ]
  in
  write_migration fixture "01_first" initial;
  let no_schema () =
    database ~read_only:true candidate (fun db ->
        Expect.int ~what:"tables" 0
          (List.length
             (Database.query db
                "SELECT name FROM sqlite_schema WHERE type='table'")))
  in
  let rejected sql pattern =
    write_migration fixture "02_second" sql;
    let* () = failed_startup candidate overrides pattern in
    no_schema ();
    Lwt.return_unit
  in
  let bom = "\xEF\xBB\xBF" in
  let* () =
    rejected "SELECT 1;\000SELECT 2;" "apply 02_second: SQL contains a NUL byte"
  in
  let* () =
    rejected
      ("CREATE TRIGGER tail AFTER INSERT ON Parent BEGIN SELECT 1; " ^ bom
     ^ "END; COMMIT; INSERT INTO Missing VALUES (1);")
      "apply 02_second: top-level COMMIT is not allowed"
  in
  let* () =
    rejected "CREATE TABLE Uncommitted (id); INSERT INTO Missing VALUES (1);"
      "apply 02_second:.*no such table: Missing"
  in
  let* () =
    rejected
      "PRAGMA foreign_keys=OFF; INSERT INTO Child VALUES (2, 99); PRAGMA \
       foreign_keys=ON;"
      "Child row 2 references missing parent in Parent"
  in
  let* () =
    Lwt_list.iter_s
      (fun control ->
        let verb =
          if control = "END" then "COMMIT"
          else List.hd (String.split_on_char ' ' control)
        in
        rejected
          ("CREATE TABLE Uncommitted (id); -- ignore;\n/* skipped */ " ^ bom
         ^ " "
          ^ String.lowercase_ascii control)
          (Printf.sprintf "apply 02_second: top-level %s is not allowed" verb))
      [
        "BEGIN";
        "COMMIT";
        "END";
        "ROLLBACK";
        "ROLLBACK TRANSACTION";
        "ROLLBACK TRANSACTION app";
      ]
  in
  write_migration fixture "01_first" (initial ^ "\nSAVEPOINT leaked;");
  let* () =
    rejected "ROLLBACK TO leaked;" "apply 02_second:.*no such savepoint: leaked"
  in
  write_migration fixture "01_first" initial;
  write_migration fixture "02_second"
    (String.concat "\n"
       [
         bom
         ^ "CREATE TRIGGER bom AFTER INSERT ON Parent BEGIN SELECT 1; SELECT \
            2; END;";
         "SAVEPOINT nested;";
         "INSERT INTO Parent VALUES (98);";
         {|ROLLBACK TRANSACTION "app name" TO SAVEPOINT nested;|};
         "INSERT INTO Parent VALUES (99);";
         "ROLLBACK TRANSACTION TO SAVEPOINT nested;";
         "INSERT INTO Parent VALUES (2);";
         "RELEASE nested;";
       ]);
  let now () = int_of_float (Unix.gettimeofday () *. 1000.) in
  let started = now () in
  let* () = with_app candidate overrides (fun _ -> Lwt.return_unit) in
  let finished = now () in
  let uuid =
    Expect.regexp
      "^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$"
  in
  database candidate (fun db ->
      Expect.strings [ "01_first"; "02_second" ] (migration_history db);
      Expect.string "child; COMMIT;"
        (Value.text (Database.one db "SELECT label FROM Events") "label");
      Expect.strings [ "1"; "2" ]
        (Database.query db "SELECT id FROM Parent ORDER BY id"
        |> List.map (fun row -> string_of_int (Value.int row "id")));
      List.iter
        (fun entry ->
          Expect.matching ~what:"migration id" uuid (Value.text entry "id");
          Expect.string "integer" (Value.text entry "startType");
          Expect.string "integer" (Value.text entry "finishType");
          let started_at = Value.int entry "started_at"
          and finished_at = Value.int entry "finished_at" in
          Expect.check
            (started <= started_at && started_at <= finished_at
           && finished_at <= finished)
            "Migration timestamps %d..%d fall outside %d..%d" started_at
            finished_at started finished;
          Expect.int ~what:"applied steps" 1
            (Value.int entry "applied_steps_count");
          let sql =
            read_file
              (fixture / Value.text entry "migration_name" / "migration.sql")
          in
          Expect.string ~what:"checksum"
            Digestif.SHA256.(digest_string sql |> to_hex)
            (Value.text entry "checksum"))
        (Database.query db
           "SELECT *, typeof(started_at) AS startType, typeof(finished_at) AS \
            finishType FROM _migrations"));
  let state () =
    database ~read_only:true candidate (fun db ->
        List.map
          (fun table ->
            Database.query db
              (Printf.sprintf "SELECT * FROM %s ORDER BY rowid" table))
          [ "sqlite_schema"; "_migrations"; "Parent"; "Child"; "Events" ])
  in
  let original = state () in
  let unchanged () =
    Expect.check
      (state () = original)
      "Expected the candidate database to be unchanged"
  in
  write_migration fixture "03_change"
    "ALTER TABLE Events ADD COLUMN extra; UPDATE Events SET label='changed';";
  write_migration fixture "04_fail" "INSERT INTO Missing VALUES (1)";
  let* () =
    failed_startup candidate overrides "apply 04_fail:.*no such table: Missing"
  in
  unchanged ();
  List.iter (fun name -> remove (fixture / name)) [ "03_change"; "04_fail" ];
  let older = scratch / "older" in
  write_migration older "01_first" initial;
  let* () =
    failed_startup candidate
      [ set "MIGRATIONS_DIR" older ]
      "02_second, which this build does not have"
  in
  unchanged ();
  database candidate (fun db -> Database.exec db "PRAGMA journal_mode=DELETE");
  write_migration fixture "01_first" (initial ^ "\n-- changed");
  let* () =
    failed_startup candidate overrides
      "01_first changed after the database applied it"
  in
  database ~read_only:true candidate (fun db ->
      Expect.string "delete"
        (Value.text (Database.one db "PRAGMA journal_mode") "journal_mode"));
  unchanged ();
  write_migration fixture "01_first" initial;
  database candidate (fun db ->
      Database.exec db
        "INSERT INTO _migrations (id, checksum, migration_name) VALUES \
         ('failed', '', '02_second')");
  let* () =
    failed_startup candidate overrides
      "02_second failed in the database and is not resolved"
  in
  database candidate (fun db ->
      Database.exec db
        "UPDATE _migrations SET rolled_back_at=1 WHERE id='failed'");
  let* () =
    with_app candidate overrides (fun _ ->
        database candidate (fun db ->
            Expect.strings [ "01_first"; "02_second" ] (migration_history db));
        Lwt.return_unit)
  in
  database candidate (fun db ->
      Database.exec db
        "INSERT INTO _migrations (id, checksum, migration_name, finished_at) \
         SELECT 'duplicate', checksum, migration_name, finished_at FROM \
         _migrations WHERE migration_name = '02_second' AND rolled_back_at IS \
         NULL");
  let* () =
    failed_startup candidate overrides
      "02_second has duplicate successful history entries"
  in
  database candidate (fun db ->
      Database.exec db
        "DELETE FROM _migrations WHERE id='duplicate' OR \
         migration_name='01_first'");
  let* () =
    failed_startup candidate overrides
      "01_first is missing before the applied migration 02_second"
  in
  let unreadable = scratch / "unreadable-migrations" in
  mkdir_p (unreadable / "01_missing_file");
  let* () =
    failed_startup candidate
      [ set "MIGRATIONS_DIR" unreadable ]
      "Cannot migrate the database: read migration \
       .*01_missing_file/migration.sql"
  in
  failed_startup
    (scratch / "no-parent" / "refused.db")
    [] "Cannot migrate the database: SQLite .*refused.db"

let test_concurrent_startup filename lock =
  let path = scratch / filename in
  let reader = Sqlite3.db_open path in
  Database.exec reader "CREATE TABLE StartupLock (id)";
  Database.exec reader lock;
  Database.exec reader "SELECT * FROM StartupLock";
  let servers = ref [] and reader_open = ref true in
  Lwt.finalize
    (fun () ->
      let* ports = Server.available_ports 2 in
      let* () =
        Lwt_list.iter_s
          (fun port ->
            let* server =
              Server.spawn ~port:(string_of_int port) executable
                (environment path [])
            in
            servers := !servers @ [ server ];
            Lwt.return_unit)
          ports
      in
      let left, right =
        match !servers with
        | [ left; right ] -> (left, right)
        | _ -> assert false
      in
      Expect.check (left.origin <> right.origin) "Expected distinct origins";
      let locked = Expect.regexp "SQLite journal mode is locked" in
      let* () =
        Lwt.join
          (List.map (fun server -> Server.wait_for_log server locked) !servers)
      in
      Database.exec reader "COMMIT";
      Seed.Sql.close reader;
      reader_open := false;
      let* () = Lwt.join [ Server.ready left; Server.ready right ] in
      database path (fun db ->
          Expect.string "wal"
            (Value.text (Database.one db "PRAGMA journal_mode") "journal_mode");
          Expect.strings migration_names (migration_history db));
      Lwt.return_unit)
    (fun () ->
      if !reader_open then Seed.Sql.close reader;
      let running = List.for_all Server.running !servers in
      let* logs = Lwt_list.map_s Server.stop !servers in
      List.iter
        (Expect.not_matching ~what:"server log" Server.address_in_use)
        logs;
      if not !reader_open then
        Expect.check running "%s" (String.concat "\n" logs);
      Lwt.return_unit)

let sha256 bytes = Digestif.SHA256.(digest_string bytes |> to_hex)

let test_invalid_checkpoints origin log path snapshot audit_id =
  let valid = read_file snapshot in
  let live_state () =
    database ~read_only:true path (fun db ->
        ( Database.query db "SELECT * FROM LeagueSettings",
          Database.query db "SELECT * FROM LeagueTransaction ORDER BY id" ))
  in
  let route = Printf.sprintf "/api/admin/snapshots/%d" audit_id in
  let* preview = Fetch.request ~headers:(Fetch.bearer token) (origin ^ route) in
  Expect.int ~what:"preview status" 200 preview.status;
  let revision = Yojson.Safe.Util.member "revision" (Fetch.json preview) in
  let set_digest bytes =
    database path (fun db ->
        Seed.Sql.run db
          ~params:[ Value.Text (sha256 bytes); Value.Int audit_id ]
          "UPDATE LeagueTransaction SET snapshotDigest=? WHERE id=?")
  in
  let* () =
    Lwt_list.iter_s
      (fun (sql, diagnostic) ->
        write_file snapshot valid;
        database snapshot (fun db -> Database.exec db sql);
        let invalid = read_file snapshot in
        (* Match the file digest so each fixture reaches the SQLite integrity checks. *)
        set_digest invalid;
        let live = live_state () in
        let* () =
          Lwt_list.iter_s
            (fun rollback ->
              let* response =
                if rollback then
                  Fetch.request ~meth:`POST
                    ~headers:(Fetch.json_body (Fetch.bearer token))
                    ~body:
                      (Yojson.Safe.to_string
                         (`Assoc
                            [
                              ("confirmation", `String "ROLLBACK");
                              ("reason", `String "Invalid checkpoint");
                              ("revision", revision);
                            ]))
                    (origin ^ route ^ "/rollback")
                else Fetch.request ~headers:(Fetch.bearer token) (origin ^ route)
              in
              if response.status <> 409 then
                Expect.fail "Expected 409, got %d:\n%s" response.status (log ());
              Expect.string "SNAPSHOT_INVALID" (Fetch.error_code response);
              Expect.check
                (live_state () = live)
                "Expected the live league to be unchanged";
              Expect.check
                (read_file snapshot = invalid)
                "Expected the checkpoint file to be unchanged";
              Lwt.return_unit)
            [ false; true ]
        in
        Expect.matching ~what:"server log" (Expect.regexp diagnostic) (log ());
        Lwt.return_unit)
      [
        ( "DELETE FROM _migrations",
          "checkpoint has no applied migration history" );
        ( "PRAGMA ignore_check_constraints=ON; UPDATE LeagueSettings SET \
           popularity=101",
          "CHECK constraint failed in LeagueSettings" );
        ( {|DROP INDEX Team_abbreviation_key;
            CREATE UNIQUE INDEX Team_abbreviation_key ON Team(lower(abbreviation));
            PRAGMA writable_schema=ON;
            UPDATE sqlite_schema SET sql='CREATE UNIQUE INDEX Team_abbreviation_key ON Team(abbreviation)'
            WHERE name='Team_abbreviation_key';|},
          "missing from index Team_abbreviation_key" );
      ]
  in
  write_file snapshot valid;
  set_digest valid;
  Lwt.return_unit

let test_credentials () =
  let path = scratch / "credentials.db" in
  let directory = scratch / "credentials" in
  Unix.mkdir directory 0o755;
  let file = directory / "admin-token" in
  let admin = String.make 32 'e' in
  let production = [ set "APP_ENV" "production"; set "ADMIN_TOKEN" admin ] in
  let weak = " " ^ String.make 31 'w' ^ "\n" in
  let message =
    "League Office authentication: Production ADMIN_TOKEN must have at least \
     32 characters"
  in
  let* () =
    failed_startup path (production @ [ set "ADMIN_TOKEN" "dev" ]) message
  in
  let* () =
    failed_startup path (production @ [ set "ADMIN_TOKEN" weak ]) message
  in
  let credentials = production @ [ set "CREDENTIALS_DIRECTORY" directory ] in
  write_file file weak;
  let* () = failed_startup path credentials message in
  let* () =
    failed_startup path (credentials @ [ set "APP_ENV" "development" ]) message
  in
  Expect.check (not (exists path)) "Expected no database after failed startups";
  let authenticate origin value =
    let* response =
      Fetch.request ~headers:(Fetch.bearer value)
        (origin ^ "/api/admin/snapshots")
    in
    Lwt.return response.status
  in
  let* () =
    with_app path
      (production @ [ set "ADMIN_TOKEN" ("  " ^ admin ^ "  ") ])
      (fun app ->
        let* status = authenticate app.origin admin in
        Expect.int ~what:"admin status" 200 status;
        Lwt_list.iter_s
          (fun route ->
            let* result =
              Fetch.request ~timeout:5. ~headers:(Fetch.bearer admin)
                (app.origin ^ "/api/" ^ route)
            in
            Expect.int ~what:route 503 result.status;
            Expect.string "UNAVAILABLE" (Fetch.error_code result);
            Lwt.return_unit)
          [
            "admin/settings";
            "standings";
            "standings?season=2026";
            "schedule?season=2026";
          ])
  in
  let from_file = String.make 32 'f' in
  write_file file ("  " ^ from_file ^ "\n");
  with_app path credentials (fun app ->
      let* environment_token = authenticate app.origin admin in
      Expect.int ~what:"environment token status" 401 environment_token;
      let* file_token = authenticate app.origin from_file in
      Expect.int ~what:"file token status" 200 file_token;
      Lwt.return_unit)

let test_static_root static_dir unused =
  let env = [ set "STATIC_DIR" static_dir ] in
  let db = static_dir / "private.db" in
  let* () = failed_startup db env "STATIC_DIR: overlaps DB_PATH" in
  Expect.check (not (exists db)) "Expected no database inside STATIC_DIR";
  let* () =
    failed_startup unused
      (env @ [ set "SNAPSHOT_DIR" (static_dir / "private") ])
      "overlaps SNAPSHOT_DIR"
  in
  let* () =
    failed_startup unused
      (env
      @ [
          set "CREDENTIALS_DIRECTORY" static_dir;
          set "ADMIN_TOKEN" (String.make 32 't');
        ])
      "overlaps CREDENTIALS_DIRECTORY"
  in
  let private_path = scratch / "private.txt" in
  write_file private_path "private fixture";
  let link = static_dir / "assets" / "link" in
  let* () =
    Lwt_list.iter_s
      (fun create ->
        create link;
        let* () = failed_startup unused env "STATIC_DIR:.*link" in
        Unix.unlink link;
        Lwt.return_unit)
      [
        (fun link -> Unix.symlink private_path link);
        (fun link -> Unix.symlink scratch link);
        (fun link -> Unix.link private_path link);
      ]
  in
  let index = static_dir / "index.html" in
  Unix.rename index (index ^ ".bak");
  Unix.symlink private_path index;
  let* () = failed_startup unused env "STATIC_DIR:.*index.html" in
  Unix.rename (index ^ ".bak") index;
  Lwt.return_unit

let status_of origin route =
  let* response = Fetch.request (origin ^ route) in
  Lwt.return response.status

let test_file_failures origin log static_dir =
  let file = static_dir / "ordinary.txt" in
  let* () =
    if Unix.getuid () <> 0 then begin
      Unix.chmod file 0;
      let* denied = Fetch.request (origin ^ "/ordinary.txt") in
      Expect.int ~what:"unreadable file status" 403 denied.status;
      Expect.string ~what:"unreadable file body" "" denied.body;
      Unix.chmod file 0o600;
      Lwt.return_unit
    end
    else Lwt.return_unit
  in
  Unix.unlink file;
  let* removed = status_of origin "/ordinary.txt" in
  Expect.int ~what:"removed file status" 404 removed;
  Unix.symlink (scratch / "private.txt") file;
  let* linked = status_of origin "/ordinary.txt" in
  Expect.int ~what:"symlinked file status" 403 linked;
  Expect.matching ~what:"server log"
    (Expect.regexp "Static file failed")
    (log ());
  let fonts = static_dir / "fonts" in
  Unix.rename fonts (fonts ^ ".bak");
  Unix.symlink (fonts ^ ".bak") fonts;
  let* font = status_of origin "/fonts/fixture.woff2" in
  Expect.int ~what:"symlinked folder status" 404 font;
  write_file (static_dir / "new.txt") "not in release";
  let* added = status_of origin "/new.txt" in
  Expect.int ~what:"new file status" 404 added;
  Lwt.return_unit

let check_raw_head origin route length =
  let* bytes = Fetch.raw ~meth:"HEAD" origin route in
  let end_, _ = Fetch.parse_head bytes in
  let headers = String.sub bytes 0 end_ in
  Expect.matching ~what:"HEAD status" (Expect.regexp "^HTTP/1\\.1 200 ") headers;
  Expect.matching ~what:"HEAD headers"
    (Expect.regexp ~caseless:true ~multiline:true
       (Printf.sprintf "^content-length: %d\r?$" length))
    headers;
  Expect.int
    ~what:("HEAD response length for " ^ route)
    (end_ + 4) (String.length bytes);
  Lwt.return_unit

let content_security_policy =
  "default-src 'self'; frame-ancestors 'none'; base-uri 'none'; object-src \
   'none'; form-action 'self'"

let check_file ?expected ?content_type origin route =
  let* get = Fetch.request (origin ^ route) in
  let* head = Fetch.request ~meth:`HEAD (origin ^ route) in
  let cache =
    if String.starts_with ~prefix:"/assets/" route then
      "public, max-age=31536000, immutable"
    else "no-cache"
  in
  List.iter
    (fun (response : Fetch.response) ->
      Expect.int ~what:("status of " ^ route)
        (if expected = None then 404 else 200)
        response.status;
      match expected with
      | None -> ()
      | Some expected ->
          let header name = Fetch.header response name in
          Expect.string_opt
            ~what:("content type of " ^ route)
            content_type (header "content-type");
          Expect.string_opt
            ~what:("content length of " ^ route)
            (Some (string_of_int (String.length expected)))
            (header "content-length");
          Expect.string_opt
            ~what:("cache control of " ^ route)
            (Some cache) (header "cache-control");
          Expect.string_opt (Some "nosniff") (header "x-content-type-options");
          Expect.string_opt (Some content_security_policy)
            (header "content-security-policy"))
    [ get; head ];
  List.iter
    (fun name ->
      Expect.string_opt
        ~what:(name ^ " of HEAD " ^ route)
        (Fetch.header get name) (Fetch.header head name))
    [ "cache-control"; "content-type"; "content-length"; "etag" ];
  Expect.int ~what:"HEAD body length" 0 (String.length head.body);
  Option.iter
    (fun expected ->
      Expect.check (get.body = expected) "Unexpected body for %s" route)
    expected;
  Lwt.return (Fetch.header get "etag")

let all_matches pattern text =
  Re.all (Expect.regexp pattern) text
  |> List.map (fun group -> Re.Group.get group 1)

let navigation_routes () =
  let paths file pattern =
    all_matches pattern (read_file ("frontend/src" / file))
  in
  let pages =
    paths "App.tsx" {|\bpath:\s*["']([^"']+)["']|}
    |> List.filter (fun path -> not (String.contains path '*'))
  in
  let office = paths "office/routes.tsx" {|\bpath:\s*["']([^"']*)["']|} in
  let screen =
    paths "screen/routes.tsx" {|\[\s*["']([^"']+)["']\s*,\s*Screen\w+|}
  in
  Expect.check
    (List.length pages >= 13
    && List.length office >= 11
    && List.length screen >= 5)
    "Check the frontend route definitions";
  let params = [ ("id", "123"); ("abbr", "BOS"); ("slug", "lebron-james") ] in
  let parameter = Expect.regexp {|:(\w+)|} in
  List.map
    (fun path ->
      "/"
      ^ Re.replace parameter path ~f:(fun group ->
          let name = Re.Group.get group 1 in
          match List.assoc_opt name params with
          | Some value -> value
          | None -> Expect.fail "Supply a sample for :%s" name))
    pages
  @ List.map
      (fun path -> if path = "" then "/office" else "/office/" ^ path)
      office
  @ ("/screen" :: List.map (fun path -> "/screen/" ^ path) screen)

let test_responses origin static_dir =
  let index = read_file (static_dir / "index.html") in
  let html = "text/html; charset=utf-8" in
  let page route =
    Lwt.map ignore (check_file ~expected:index ~content_type:html origin route)
  in
  let* () = page "/" in
  let* () =
    Lwt_list.iter_s
      (fun route ->
        let* () = page route in
        page (route ^ "/"))
      (navigation_routes ())
  in
  let* () =
    Lwt_list.iter_s
      (fun (mixed, canonical) ->
        Lwt_list.iter_s
          (fun meth ->
            let* bytes = Fetch.raw ~meth origin mixed in
            let _, redirect = Fetch.parse_head bytes in
            Expect.int ~what:("redirect of " ^ mixed) 308 redirect.status;
            Expect.string_opt ~what:"location" (Some canonical)
              (Fetch.header redirect "location");
            Lwt.return_unit)
          [ "GET"; "HEAD" ])
      [
        ("/TeaMs/BOS?x=A%2FB&x=1", "/teams/BOS?x=A%2FB&x=1");
        ("/Office/Draft/", "/office/draft/");
        ("/Screen/Standings?rotate=20", "/screen/standings?rotate=20");
      ]
  in
  let* () =
    Lwt_list.iter_s
      (fun (route, content_type) ->
        let expected = read_file (static_dir ^ route) in
        let* tag = check_file ~expected ~content_type origin route in
        let tag =
          match tag with
          | Some tag -> tag
          | None -> Expect.fail "Expected an ETag for %s" route
        in
        let* stale =
          Fetch.request
            ~headers:[ ("If-None-Match", {|"old-release"|}) ]
            (origin ^ route)
        in
        Expect.int ~what:"stale status" 200 stale.status;
        Expect.check (stale.body = expected) "Unexpected stale body for %s"
          route;
        Lwt_list.iter_s
          (fun meth ->
            let* cached =
              Fetch.request ~meth
                ~headers:[ ("If-None-Match", {|"other", |} ^ tag) ]
                (origin ^ route)
            in
            Expect.int ~what:"cached status" 304 cached.status;
            Expect.string_opt ~what:"cached ETag" (Some tag)
              (Fetch.header cached "etag");
            Expect.int ~what:"cached body length" 0 (String.length cached.body);
            Lwt.return_unit)
          [ `GET; `HEAD ])
      [
        ("/assets/app-abc.js", "application/javascript");
        ("/fonts/fixture.woff2", "font/woff2");
        ("/ordinary.txt", "text/plain");
        ("/large.bin", "application/octet-stream");
      ]
  in
  let* () = check_raw_head origin "/office/audit" (String.length index) in
  let* () =
    check_raw_head origin "/large.bin"
      (Unix.stat (static_dir / "large.bin")).st_size
  in
  let* () =
    Lwt_list.iter_s
      (fun route -> Lwt.map ignore (check_file origin route))
      [
        "/missing.js";
        "/assets/missing.js";
        "/office/missing.js";
        "/Ordinary.txt";
        "/API/teams";
      ]
  in
  let* errors =
    Lwt_list.map_s
      (fun route ->
        let* response = Fetch.request (origin ^ route) in
        Expect.int ~what:("status of " ^ route) 404 response.status;
        Expect.matching ~what:"content type"
          (Expect.regexp "application/json")
          (Option.value (Fetch.header response "content-type") ~default:"");
        Expect.string "NOT_FOUND" (Fetch.error_code response);
        Lwt.return (Fetch.json response))
      [ "/api"; "/api/missing" ]
  in
  (match errors with
  | [ first; second ] ->
      Expect.check
        (Yojson.Safe.equal first second)
        "Expected identical 404 bodies"
  | _ -> assert false);
  Lwt.return_unit

let relative_to base path =
  let parts path = List.filter (( <> ) "") (String.split_on_char '/' path) in
  let rec strip = function
    | x :: xs, y :: ys when x = y -> strip (xs, ys)
    | rest -> rest
  in
  let base, target = strip (parts base, parts path) in
  String.concat "/" (List.map (fun _ -> "..") base @ target)

let test_serving () =
  let static_dir = scratch / "static" in
  mkdir_p (static_dir / "assets");
  Unix.mkdir (static_dir / "fonts") 0o755;
  write_file (static_dir / "index.html") "<!doctype html><title>NBA Sim</title>";
  write_file (static_dir / "assets" / "app-abc.js") "console.log('sim');";
  write_file (static_dir / "fonts" / "fixture.woff2") "font fixture bytes";
  write_file (static_dir / "ordinary.txt") "a static file";
  write_file (static_dir / "large.bin")
    (String.make ((2 * 1024 * 1024) + 17) (Char.chr 131));
  let unused = scratch / "unused.db" in
  let* () = test_static_root static_dir unused in
  let* () =
    Lwt_list.iter_s
      (fun value ->
        failed_startup unused
          [ set "PORT" value ]
          "PORT: must be an integer between 1 and 65535")
      [ ""; "bad"; "0"; "65536" ]
  in
  let* () =
    failed_startup unused
      [ set "BIND_ADDRESS" "invalid address" ]
      "BIND_ADDRESS:"
  in
  let* () =
    Lwt_list.iter_s
      (fun value ->
        failed_startup unused
          [ set "SNAPSHOT_LIMIT" value ]
          "League Office configuration: SNAPSHOT_LIMIT")
      [ "0"; "-1"; "bad" ]
  in
  let* () =
    failed_startup unused
      [ set "BIND_ADDRESS" "0.0.0.0"; set "SNAPSHOT_LIMIT" "0" ]
      "SNAPSHOT_LIMIT"
  in
  let* () =
    failed_startup unused [ set "STATIC_DIR" scratch ] "STATIC_DIR:.*index.html"
  in
  let* () =
    failed_startup unused
      [ set "STATIC_DIR" (static_dir / "index.html") ]
      "STATIC_DIR:.*not a directory"
  in
  let* () =
    Lwt_list.iter_s
      (fun value ->
        failed_startup unused
          [ set "BIND_ADDRESS" "0.0.0.0"; ("ADMIN_TOKEN", value) ]
          "League Office authentication: A non-loopback listener requires an \
           explicit ADMIN_TOKEN")
      [ None; Some ""; Some "dev" ]
  in
  Expect.check
    (not (exists unused))
    "Expected no database after failed startups";
  let path = scratch / "league space ?#%2F&=.db" in
  let* () =
    with_app
      (relative_to (Sys.getcwd ()) path)
      [ set "STATIC_DIR" static_dir ]
      (fun app ->
        let origin = app.origin and log () = Server.log app in
        database path (fun db ->
            Expect.strings migration_names (migration_history db);
            Database.exec db opening_data);
        let* teams = Fetch.request (origin ^ "/api/teams") in
        Expect.int ~what:"teams status" 200 teams.status;
        Expect.int ~what:"teams" 32
          (List.length
             Yojson.Safe.Util.(Fetch.json teams |> member "teams" |> to_list));
        let* created =
          Fetch.request ~meth:`POST
            ~headers:(Fetch.json_body (Fetch.bearer token))
            ~body:{|{"reason":"Startup smoke"}|}
            (origin ^ "/api/admin/snapshots")
        in
        Expect.int ~what:"snapshot status" 201 created.status;
        let audit_id =
          Yojson.Safe.Util.(Fetch.json created |> member "auditId" |> to_int)
        in
        let snapshot_file =
          database path (fun db ->
              Value.text
                (Database.one db ~params:[ Value.Int audit_id ]
                   "SELECT snapshotFile FROM LeagueTransaction WHERE id = ?")
                "snapshotFile")
        in
        let snapshot = scratch / ".nba-snapshots" / snapshot_file in
        Expect.check (exists snapshot) "Expected the checkpoint file %s"
          snapshot;
        database snapshot (fun db ->
            Expect.strings migration_names (migration_history db);
            Expect.int ~what:"checkpoint teams" 32
              (Value.int
                 (Database.one db "SELECT COUNT(*) AS total FROM Team")
                 "total"));
        Expect.check
          (not (exists (scratch / "league space ")))
          "Expected the path to stay whole";
        let* () = test_invalid_checkpoints origin log path snapshot audit_id in
        let dump_dir = scratch / "dump" in
        let* code, stderr = dump_database "http://example.invalid" dump_dir in
        Expect.check (code <> Some 0) "Expected the remote HTTP dump to fail";
        Expect.matching ~what:"dump error"
          (Expect.regexp "requires HTTPS for remote downloads")
          stderr;
        Expect.check (not (exists dump_dir)) "Expected no dump directory";
        let* code, stderr = dump_database origin dump_dir in
        Expect.check (code = Some 0) "%s" stderr;
        Expect.int ~what:"dump directory mode" 0o700
          ((Unix.stat dump_dir).st_perm land 0o777);
        let dump =
          match Array.to_list (Sys.readdir dump_dir) with
          | [ dump ] -> dump
          | artifacts ->
              Expect.fail "Expected one dump, got %d" (List.length artifacts)
        in
        Expect.matching ~what:"dump name"
          (Expect.regexp {|^nba-sim-.+\.db$|})
          dump;
        let dump_path = dump_dir / dump in
        Expect.int ~what:"dump mode" 0o600
          ((Unix.stat dump_path).st_perm land 0o777);
        database dump_path (fun db ->
            Expect.string "ok"
              (Value.text (Database.one db "PRAGMA quick_check") "quick_check");
            Expect.string snapshot_file
              (Value.text
                 (Database.one db ~params:[ Value.Int audit_id ]
                    "SELECT snapshotFile FROM LeagueTransaction WHERE id = ?")
                 "snapshotFile"));
        let* () = test_responses origin static_dir in
        test_file_failures origin log static_dir)
  in
  with_app ~cwd:static_dir path
    [ set "STATIC_DIR" "" ]
    (fun app ->
      let* root = status_of app.origin "/" in
      Expect.int ~what:"root status without STATIC_DIR" 404 root;
      let* file = status_of app.origin "/ordinary.txt" in
      Expect.int ~what:"file status without STATIC_DIR" 404 file;
      Lwt.return_unit)

let test_launcher () =
  let* () =
    Lwt.catch
      (fun () ->
        let* _ = Server.spawn (scratch / "missing-executable") [] in
        Expect.fail "Expected a missing executable to fail")
      (function
        | Unix.Unix_error (Unix.ENOENT, _, _) -> Lwt.return_unit
        | error -> Lwt.reraise error)
  in
  let stubborn = scratch / "stubborn" in
  write_file ~perm:0o700 stubborn
    "#!/bin/sh\ntrap '' TERM\necho started \"$PORT\"\nexec sleep 1000\n";
  let* child = Server.spawn stubborn [] in
  Lwt.finalize
    (fun () ->
      let* () = Server.wait_for_log child (Expect.regexp "started") in
      Expect.string
        ("started "
        ^ string_of_int (Option.get (Uri.port (Uri.of_string child.origin))))
        (String.trim (Server.log child));
      Lwt.return_unit)
    (fun () ->
      let* _ = Lwt.both (Server.stop child) (Server.stop child) in
      let* status = Server.wait_for_exit child 0.1 in
      Expect.check
        (status = Some (Unix.WSIGNALED Sys.sigkill))
        "Expected SIGKILL";
      Lwt.return_unit)

let () =
  Lwt_main.run
    (Lwt.catch
       (fun () ->
         let* () = test_launcher () in
         let* () = test_rejected_migrations () in
         let* () = test_concurrent_startup "backend.db" "BEGIN" in
         let* () =
           test_concurrent_startup "backend-exclusive.db" "BEGIN EXCLUSIVE"
         in
         let* () = test_credentials () in
         let* () = test_serving () in
         print_endline "Backend migration and startup smoke passed";
         Lwt.return_unit)
       (function
         | Expect.Failed message ->
             prerr_endline message;
             exit 1
         | error -> Lwt.reraise error))
