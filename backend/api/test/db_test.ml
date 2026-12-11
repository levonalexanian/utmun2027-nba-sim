module Db = League_api__Db
open Db

exception Original_error

let () =
  let path = Filename.temp_file "nba-api-pool-" ".db" in
  Fun.protect
    ~finally:(fun () -> Sys.remove path)
    (fun () ->
      let pool = Db.pool path in
      let request = Dream.request "" in
      Dream.set_field request Db.request_pool pool;
      Lwt_main.run
        (Lwt.finalize
           (fun () ->
             let* () =
               Lwt.catch
                 (fun () ->
                   Db.use request (fun db ->
                       Db.transaction db (fun db ->
                           let* () = Db.exec db "ROLLBACK" [] in
                           Lwt.fail Original_error)))
                 (function
                   | Original_error -> Lwt.return_unit | error -> Lwt.fail error)
             in
             let+ answer =
               Db.use request (fun db ->
                   Db.scalar_int db "SELECT 42 AS value" [])
             in
             assert (answer = 42))
           (fun () -> Db.Pool.drain pool)))
