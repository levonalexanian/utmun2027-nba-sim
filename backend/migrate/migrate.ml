type migration = { name : string; sql : string; checksum : string }
type result = { applied_names : string list; head : string }

exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt

let filesystem operation run =
  try run () with
  | Sys_error message -> fail "%s: %s" operation message
  | Unix.Unix_error (error, _, path) ->
      fail "%s: %s: %s" operation path (Unix.error_message error)

let sqlite operation run =
  try run ()
  with
  | Sqlite3.Error message
  | Sqlite3.SqliteError message
  | Sqlite3.DataTypeError message
  ->
    fail "%s: %s" operation message

let create_migrations_table =
  {|CREATE TABLE IF NOT EXISTS "_migrations" (
    "id"                    TEXT PRIMARY KEY NOT NULL,
    "checksum"              TEXT NOT NULL,
    "finished_at"           DATETIME,
    "migration_name"        TEXT NOT NULL,
    "logs"                  TEXT,
    "rolled_back_at"        DATETIME,
    "started_at"            DATETIME NOT NULL DEFAULT current_timestamp,
    "applied_steps_count"   INTEGER UNSIGNED NOT NULL DEFAULT 0
)|}

let read_migrations dir =
  let names =
    filesystem ("read migrations directory " ^ dir) (fun () ->
        Sys.readdir dir |> Array.to_list
        |> List.filter (fun name -> Sys.is_directory (Filename.concat dir name)))
  in
  if names = [] then fail "the app has no migration in %s" dir;
  List.sort String.compare names
  |> List.map (fun name ->
      let path = Filename.concat (Filename.concat dir name) "migration.sql" in
      let sql =
        filesystem ("read migration " ^ path) (fun () ->
            In_channel.with_open_bin path In_channel.input_all)
      in
      let checksum = Digestif.SHA256.(digest_string sql |> to_hex) in
      { name; sql; checksum })

let bad_rc db operation rc =
  fail "%s: %s (%s)" operation (Sqlite3.Rc.to_string rc) (Sqlite3.errmsg db)

let check db operation = function
  | Sqlite3.Rc.OK | Sqlite3.Rc.DONE -> ()
  | rc -> bad_rc db operation rc

let exec db operation sql =
  check db operation (sqlite operation (fun () -> Sqlite3.exec db sql))

let with_statement db operation sql run =
  sqlite operation (fun () ->
      let stmt = Sqlite3.prepare db sql in
      let finalization = ref (Ok Sqlite3.Rc.OK) in
      let result =
        Fun.protect
          ~finally:(fun () ->
            finalization :=
              try Ok (Sqlite3.finalize stmt) with exn -> Result.Error exn)
          (fun () -> run stmt)
      in
      (match !finalization with
      | Ok rc -> check db operation rc
      | Result.Error exn -> raise exn);
      result)

let with_database ?mode path run =
  let operation = "SQLite " ^ path in
  sqlite operation (fun () ->
      let db = Sqlite3.db_open ?mode path in
      match run db with
      | result ->
          if not (Sqlite3.db_close db) then fail "%s: could not close" operation;
          result
      | exception exn ->
          let backtrace = Printexc.get_raw_backtrace () in
          (try ignore (Sqlite3.db_close db)
           with Sqlite3.Error _ | Sqlite3.SqliteError _ -> ());
          Printexc.raise_with_backtrace exn backtrace)

let now_ms () = Int64.of_float (Unix.gettimeofday () *. 1000.)

let uuid db =
  with_statement db "generate migration ID" "SELECT randomblob(16)" (fun stmt ->
      match Sqlite3.step stmt with
      | Sqlite3.Rc.ROW ->
          let bytes = Sqlite3.column_blob stmt 0 in
          Printf.sprintf "%08lx-%04x-%04x-%04x-%012Lx"
            (String.get_int32_be bytes 0)
            (String.get_uint16_be bytes 4)
            (String.get_uint16_be bytes 6 land 0x0fff lor 0x4000)
            (String.get_uint16_be bytes 8 land 0x3fff lor 0x8000)
            (Int64.logand (String.get_int64_be bytes 8) 0xffffffffffffL)
      | rc -> bad_rc db "generate migration ID" rc)

type history_entry = {
  migration_name : string;
  checksum : string;
  finished : bool;
  rolled_back : bool;
}

module Names = Set.Make (String)
module Checksums = Map.Make (String)

let read_history db =
  let operation = "read _migrations" in
  with_statement db operation
    {|SELECT migration_name, checksum, finished_at IS NOT NULL, rolled_back_at IS NOT NULL
      FROM "_migrations"|}
    (fun stmt ->
      let rec rows entries =
        match Sqlite3.step stmt with
        | Sqlite3.Rc.ROW ->
            let entry =
              {
                migration_name = Sqlite3.column_text stmt 0;
                checksum = Sqlite3.column_text stmt 1;
                finished = Sqlite3.column_bool stmt 2;
                rolled_back = Sqlite3.column_bool stmt 3;
              }
            in
            rows (entry :: entries)
        | Sqlite3.Rc.DONE -> entries
        | rc -> bad_rc db operation rc
      in
      rows [])

let pending_migrations db migrations =
  let checksums =
    List.fold_left
      (fun known (migration : migration) ->
        Checksums.add migration.name migration.checksum known)
      Checksums.empty migrations
  in
  let applied_names =
    List.fold_left
      (fun applied_names entry ->
        let name = entry.migration_name in
        if entry.rolled_back then applied_names
        else if not entry.finished then
          fail
            "the migration %s failed in the database and is not resolved: \
             repair the database, then delete or mark its history row as \
             rolled back"
            name
        else if Names.mem name applied_names then
          fail "the migration %s has duplicate successful history entries" name
        else
          match Checksums.find_opt name checksums with
          | None ->
              fail
                "the database has the migration %s, which this build does not \
                 have: run a build that has it"
                name
          | Some checksum when checksum <> entry.checksum ->
              fail
                "the migration %s changed after the database applied it: \
                 restore its file, and write a new migration instead"
                name
          | Some _ -> Names.add name applied_names)
      Names.empty (read_history db)
  in
  let is_applied migration = Names.mem migration.name applied_names in
  let rec skip_applied = function
    | migration :: remaining when is_applied migration -> skip_applied remaining
    | pending -> pending
  in
  let pending = skip_applied migrations in
  (match pending with
  | missing :: _ -> (
      match List.find_opt is_applied pending with
      | Some later ->
          fail "the migration %s is missing before the applied migration %s"
            missing.name later.name
      | None -> ())
  | [] -> ());
  pending

let record_migration db (migration : migration) ~id ~started =
  let operation = "record " ^ migration.name in
  with_statement db operation
    {|INSERT INTO "_migrations"
        (id, checksum, finished_at, migration_name, started_at, applied_steps_count)
      VALUES (?1, ?2, ?3, ?4, ?5, 1)|}
    (fun stmt ->
      let check = check db operation in
      check (Sqlite3.bind_text stmt 1 id);
      check (Sqlite3.bind_text stmt 2 migration.checksum);
      check (Sqlite3.bind_int64 stmt 3 (now_ms ()));
      check (Sqlite3.bind_text stmt 4 migration.name);
      check (Sqlite3.bind_int64 stmt 5 started);
      check (Sqlite3.step stmt))

exception Wal_busy

let journal_mode db operation sql =
  let mode = ref None in
  match
    sqlite operation (fun () ->
        Sqlite3.exec_not_null_no_headers db
          ~cb:(fun columns -> mode := Some columns.(0))
          sql)
  with
  | Sqlite3.Rc.OK -> (
      match !mode with
      | Some mode -> mode
      | None -> fail "%s: SQLite returned no journal mode" operation)
  | Sqlite3.Rc.BUSY -> raise Wal_busy
  | rc -> bad_rc db operation rc

let has_history db =
  let operation = "check for migration history" in
  with_statement db operation
    "SELECT 1 FROM sqlite_schema WHERE type='table' AND name='_migrations'"
    (fun stmt ->
      match Sqlite3.step stmt with
      | Sqlite3.Rc.ROW -> true
      | Sqlite3.Rc.DONE -> false
      | rc -> bad_rc db operation rc)

let preflight_history db migrations =
  if has_history db then ignore (pending_migrations db migrations)

let enable_wal path migrations on_busy =
  let operation = "enable WAL for " ^ path in
  let random = Random.State.make_self_init () in
  let rec enable attempts delay =
    match
      with_database path (fun db ->
          match journal_mode db operation "PRAGMA journal_mode" with
          | "wal" -> ()
          | _ -> (
              (try preflight_history db migrations
               with Error _ when Sqlite3.errcode db = Sqlite3.Rc.BUSY ->
                 raise Wal_busy);
              match journal_mode db operation "PRAGMA journal_mode=WAL" with
              | "wal" -> ()
              | mode ->
                  fail "%s: SQLite returned journal mode %s" operation mode))
    with
    | () -> ()
    | exception Wal_busy ->
        if attempts = 15 then on_busy ();
        if attempts = 0 then fail "%s: database is locked" operation;
        Unix.sleepf (delay +. Random.State.float random delay);
        enable (attempts - 1) (min 0.5 (delay *. 2.))
  in
  enable 15 0.01

let check_foreign_keys db =
  let operation = "check migration foreign keys" in
  with_statement db operation "PRAGMA foreign_key_check" (fun stmt ->
      match Sqlite3.step stmt with
      | Sqlite3.Rc.DONE -> ()
      | Sqlite3.Rc.ROW ->
          let row =
            if Sqlite3.column_is_null stmt 1 then "without rowid"
            else Sqlite3.column_int64 stmt 1 |> Int64.to_string
          in
          fail "%s: %s row %s references missing parent in %s" operation
            (Sqlite3.column_text stmt 0)
            row
            (Sqlite3.column_text stmt 2)
      | rc -> bad_rc db operation rc)

external migration_exec : Sqlite3.db -> string -> string = "nba_migration_exec"

let apply_migration db migration ~id =
  let operation = "apply " ^ migration.name in
  if String.contains migration.sql '\000' then
    fail "%s: SQL contains a NUL byte" operation;
  let scope = Printf.sprintf {|"migration_%s"|} id in
  exec db operation ("SAVEPOINT " ^ scope);
  (match migration_exec db migration.sql with
  | "" -> ()
  | verb -> fail "%s: top-level %s is not allowed" operation verb
  | exception Failure message -> fail "%s: %s" operation message);
  exec db operation ("RELEASE " ^ scope)

let transaction db run =
  exec db "begin migration transaction" "BEGIN IMMEDIATE";
  try
    let result = run () in
    exec db "commit migrations" "COMMIT";
    result
  with exn ->
    let backtrace = Printexc.get_raw_backtrace () in
    (try ignore (Sqlite3.exec db "ROLLBACK")
     with Sqlite3.Error _ | Sqlite3.SqliteError _ -> ());
    Printexc.raise_with_backtrace exn backtrace

let copy_checkpoint src dst =
  let backup =
    Sqlite3.Backup.init ~src ~src_name:"main" ~dst ~dst_name:"main"
  in
  let operation = "copy checkpoint for validation" in
  match Sqlite3.Backup.step backup (-1) with
  | Sqlite3.Rc.DONE -> check dst operation (Sqlite3.Backup.finish backup)
  | rc ->
      ignore (Sqlite3.Backup.finish backup);
      bad_rc dst operation rc
  | exception exn ->
      ignore (Sqlite3.Backup.finish backup);
      raise exn

let inspect_checkpoint ~db_path ~migrations_dir =
  let migrations = read_migrations migrations_dir in
  (* SQLite skips CHECK constraints on a read-only handle. *)
  with_database "" (fun db ->
      with_database ~mode:`READONLY db_path (fun src -> copy_checkpoint src db);
      let operation = "check checkpoint integrity" in
      exec db operation "PRAGMA query_only=ON";
      with_statement db operation "PRAGMA integrity_check(1)" (fun stmt ->
          match Sqlite3.step stmt with
          | Sqlite3.Rc.ROW ->
              let message = Sqlite3.column_text stmt 0 in
              if message <> "ok" then fail "%s: %s" operation message
          | Sqlite3.Rc.DONE -> fail "%s: SQLite returned no result" operation
          | rc -> bad_rc db operation rc);
      check_foreign_keys db;
      let pending = pending_migrations db migrations in
      if List.length pending = List.length migrations then
        fail "the checkpoint has no applied migration history";
      pending <> [])

let run_with_journal_hook ~on_journal_busy ~db_path ~migrations_dir =
  let migrations = read_migrations migrations_dir in
  let head = (List.hd (List.rev migrations)).name in
  enable_wal db_path migrations on_journal_busy;
  with_database db_path (fun db ->
      Sqlite3.busy_timeout db 5000;
      (* Table rebuilds need foreign keys disabled outside the transaction. *)
      exec db "disable foreign key enforcement for table rebuilds"
        "PRAGMA foreign_keys=OFF";
      transaction db (fun () ->
          exec db "create _migrations" create_migrations_table;
          let pending = pending_migrations db migrations in
          let applied_names =
            List.map
              (fun migration ->
                let started = now_ms () in
                let id = uuid db in
                apply_migration db migration ~id;
                record_migration db migration ~id ~started;
                migration.name)
              pending
          in
          check_foreign_keys db;
          { applied_names; head }))

let run = run_with_journal_hook ~on_journal_busy:(fun () -> ())

type status = { applied : string list; pending : string list }

let status ~db_path ~migrations_dir =
  let migrations = read_migrations migrations_dir in
  if not (Sys.file_exists db_path) then fail "%s does not exist" db_path;
  with_database db_path (fun db ->
      let pending =
        if has_history db then pending_migrations db migrations else migrations
      in
      let pending = List.map (fun migration -> migration.name) pending in
      let applied =
        List.filter_map
          (fun { name; _ } -> if List.mem name pending then None else Some name)
          migrations
      in
      { applied; pending })

let use_rollback_journal ~db_path =
  with_database db_path (fun db ->
      Sqlite3.busy_timeout db 5000;
      match journal_mode db "disable WAL" "PRAGMA journal_mode=DELETE" with
      | "delete" -> ()
      | mode -> fail "disable WAL: SQLite returned journal mode %s" mode
      | exception Wal_busy -> fail "disable WAL: database is locked")
