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

let require_input prisma path kind =
  let filename = Filename.concat prisma path in
  match Unix.stat filename with
  | info when info.st_kind = kind -> filename
  | _ | (exception Unix.Unix_error _) ->
      failwith ("Missing or invalid Prisma input: " ^ filename)

let input_file prisma path = require_input prisma path Unix.S_REG
let input_dir prisma path = require_input prisma path Unix.S_DIR

let check_audit_kinds prisma =
  let schema =
    input_file prisma "schema.prisma"
    |> Fun.flip In_channel.with_open_text In_channel.input_all
  in
  let names =
    String.split_on_char '\n' schema
    |> List.map String.trim
    |> List.drop_while (( <> ) "enum TransactionKind {")
    |> List.tl
    |> List.take_while (( <> ) "}")
    |> List.filter (( <> ) "")
  in
  let actual = List.map Audit_kind.to_string Audit_kind.all in
  assert (List.sort String.compare names = List.sort String.compare actual);
  assert (
    List.length actual = List.length (List.sort_uniq String.compare actual));
  List.iter
    (fun kind ->
      assert (Audit_kind.of_string (Audit_kind.to_string kind) = Some kind))
    Audit_kind.all

let prisma_argument () =
  match Array.to_list Sys.argv with
  | [ _; path ] -> path
  | _ ->
      failwith "Pass the SQLite fixture's Prisma directory as the sole argument"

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

let migrate db_path prisma =
  check_audit_kinds prisma;
  let migrations_dir = input_dir prisma "migrations" in
  ignore (Migrate.run ~db_path ~migrations_dir)
