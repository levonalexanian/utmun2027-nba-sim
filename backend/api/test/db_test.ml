module Db = League_api__Db
module Office = League_api__Office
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
      let marker_missing () =
        Db.use request (fun db ->
            let+ marker =
              scalar_int db
                "SELECT COUNT(*) AS value FROM sqlite_temp_schema WHERE \
                 name='lease_marker'"
                []
            in
            assert (marker = 0))
      in
      Lwt_main.run
        (Lwt.finalize
           (fun () ->
             let* () =
               Lwt.catch
                 (fun () ->
                   Db.use request (fun db ->
                       let* () =
                         Db.exec db "CREATE TEMP TABLE lease_marker(id)" []
                       in
                       Db.transaction db (fun db ->
                           let* () = Db.exec db "ROLLBACK" [] in
                           Lwt.fail Original_error)))
                 (function
                   | Original_error -> Lwt.return_unit | error -> Lwt.fail error)
             in
             let* () = marker_missing () in
             let* () =
               Db.use request (fun db ->
                   let* () =
                     Db.exec db "CREATE TEMP TABLE lease_marker(id)" []
                   in
                   Lwt.catch
                     (fun () -> Db.exec db "DETACH DATABASE checkpoint" [])
                     (Db.discard db "SQLite checkpoint detach"))
             in
             marker_missing ())
           (fun () -> Db.Pool.drain pool)))

let () =
  let owned = Filename.temp_file "nba-api-file-" ".db" in
  let destination = Filename.temp_file "nba-api-collision-" ".db" in
  Sys.remove destination;
  Fun.protect
    ~finally:(fun () ->
      List.iter Office.remove_private_file [ owned; destination ])
    (fun () ->
      Out_channel.with_open_bin owned (fun file ->
          Out_channel.output_string file "keep");
      let first = ref true in
      let next_path () =
        if !first then (
          first := false;
          owned)
        else destination
      in
      let actual =
        Office.create_private_copy ~next_path (fun path ->
            Out_channel.with_open_bin path (fun file ->
                Out_channel.output_string file "new");
            path)
      in
      assert (actual = destination);
      assert (In_channel.with_open_bin owned In_channel.input_all = "keep");
      assert (In_channel.with_open_bin destination In_channel.input_all = "new"))
