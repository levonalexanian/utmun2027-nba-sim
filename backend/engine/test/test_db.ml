open Engine

let ( let* ) = Lwt.bind
let regular_game_count = Engine__Schedule.game_count

let engine_unwrap = function
  | Ok value -> value
  | Error error -> failwith (Db.error_message error)

let sql_result result = Caqti_lwt.or_fail result

let assert_int expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "Expected %d, got %d" expected actual)

let require_input prisma path predicate =
  let filename = Filename.concat prisma path in
  if not (predicate filename) then
    failwith ("Missing required Prisma input: " ^ filename);
  filename

let input_file prisma path =
  require_input prisma path (fun name ->
      Sys.file_exists name && not (Sys.is_directory name))

let input_dir prisma path =
  require_input prisma path (fun name ->
      Sys.file_exists name && Sys.is_directory name)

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

let scratch () =
  let generator = Random.State.make_self_init () in
  let rec allocate () =
    let dir =
      Filename.concat
        (Filename.get_temp_dir_name ())
        (Printf.sprintf "nba-engine-test-?#%%2F-%08x%08x"
           (Random.State.bits generator)
           (Random.State.bits generator))
    in
    match Unix.mkdir dir 0o700 with
    | () -> dir
    | exception Unix.Unix_error (Unix.EEXIST, _, _) -> allocate ()
  in
  allocate ()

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
  let migrations_dir = input_dir prisma "migrations" in
  ignore (Migrate.run ~db_path ~migrations_dir)
