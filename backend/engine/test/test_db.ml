open Engine

let ( let* ) = Lwt.bind
let regular_game_count = 32 * 82 / 2

let engine_unwrap = function
  | Ok value -> value
  | Error error -> failwith (Db.error_message error)

let sql_result result = Caqti_lwt.or_fail result

let assert_int expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "Expected %d, got %d" expected actual)

let require_input db_dir path kind =
  let filename = Filename.concat db_dir path in
  match Unix.stat filename with
  | info when info.st_kind = kind -> filename
  | _ | (exception Unix.Unix_error _) ->
      failwith ("Missing or invalid database input: " ^ filename)

let input_file db_dir path = require_input db_dir path Unix.S_REG
let input_dir db_dir path = require_input db_dir path Unix.S_DIR

let transaction_kinds db_path =
  let db = Sqlite3.db_open ~mode:`READONLY db_path in
  let sql = ref "" in
  ignore
    (Sqlite3.exec_not_null_no_headers db
       ~cb:(fun row -> sql := row.(0))
       "SELECT sql FROM sqlite_schema WHERE name = 'LeagueTransaction'");
  ignore (Sqlite3.db_close db);
  let marker = {|CHECK ("kind" IN (|} in
  let rec find i =
    if String.sub !sql i (String.length marker) = marker then
      i + String.length marker
    else find (i + 1)
  in
  let start = find 0 in
  let stop = String.index_from !sql start ')' in
  String.sub !sql start (stop - start)
  |> String.split_on_char ','
  |> List.map (fun name ->
      let name = String.trim name in
      String.sub name 1 (String.length name - 2))

let check_audit_kinds db_path =
  let names = transaction_kinds db_path in
  let actual = List.map Audit_kind.to_string Audit_kind.all in
  assert (List.sort String.compare names = List.sort String.compare actual);
  assert (
    List.length actual = List.length (List.sort_uniq String.compare actual));
  List.iter
    (fun kind ->
      assert (Audit_kind.of_string (Audit_kind.to_string kind) = Some kind))
    Audit_kind.all

let db_argument () =
  match Array.to_list Sys.argv with
  | [ _; path ] -> path
  | _ -> failwith "Pass the database directory as the sole argument"

let fixture_key name = Digest.(string name |> to_hex) ^ ".db"
let connection path = Caqti_lwt_unix.connect (Engine.Sqlite_path.uri path)

let sqlite_exec db sql =
  match Sqlite3.exec db sql with
  | Sqlite3.Rc.OK -> ()
  | _ -> failwith (Sqlite3.errmsg db)

let scratch () = Filename.temp_dir "nba-engine-test-?#%2F-" ""

let with_db path f =
  let* opened = connection path in
  let* db = sql_result opened in
  let module Conn = (val db : Caqti_lwt.CONNECTION) in
  Lwt.finalize (fun () -> f db) Conn.disconnect

let with_scratch f =
  let directory = scratch () in
  Fun.protect
    ~finally:(fun () ->
      Sys.readdir directory
      |> Array.iter (fun name -> Sys.remove (Filename.concat directory name));
      Unix.rmdir directory)
    (fun () -> f directory)

let migrate db_path db_dir =
  let migrations_dir = input_dir db_dir "migrations" in
  ignore (Migrate.run ~db_path ~migrations_dir);
  check_audit_kinds db_path
