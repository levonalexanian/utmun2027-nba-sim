open Engine

let ( let* ) = Lwt.bind

let engine_unwrap = function
  | Ok value -> value
  | Error error -> failwith (Db.error_message error)

let sql_result result = Caqti_lwt.or_fail result

let assert_int expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "Expected %d, got %d" expected actual)

let rec find_prisma dir =
  let path = Filename.concat dir "prisma" in
  if Sys.file_exists (Filename.concat path "seed/00_league.sql") then path
  else
    let parent = Filename.dirname dir in
    if parent = dir then
      failwith "Could not locate the repository's Prisma migrations"
    else find_prisma parent

let connection path = Caqti_lwt_unix.connect (Uri.of_string ("sqlite3:" ^ path))

let sqlite_exec db sql =
  match Sqlite3.exec db sql with
  | Sqlite3.Rc.OK -> ()
  | _ -> failwith (Sqlite3.errmsg db)

let scratch () =
  let dir = Filename.temp_file ~temp_dir:"/tmp" "nba-engine-test-" ".scratch" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  dir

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
  let migrations_dir = Filename.concat prisma "migrations" in
  ignore (Migrate.run ~db_path ~migrations_dir)
