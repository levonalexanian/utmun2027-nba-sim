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
                   Office.detach_checkpoint db)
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
      let mask = Unix.umask 0 in
      let actual =
        Fun.protect
          ~finally:(fun () -> ignore (Unix.umask mask))
          (fun () ->
            Office.create_private_copy ~next_path (fun path ->
                assert ((Unix.stat path).st_perm = 0o600);
                Out_channel.with_open_bin path (fun file ->
                    Out_channel.output_string file "new");
                path))
      in
      assert (actual = destination);
      assert (In_channel.with_open_bin owned In_channel.input_all = "keep");
      assert (In_channel.with_open_bin destination In_channel.input_all = "new");
      Sys.remove destination;
      first := true;
      (try
         Office.create_private_copy ~next_path (fun path ->
             Out_channel.with_open_bin path (fun file ->
                 Out_channel.output_string file "partial");
             raise Original_error)
       with Original_error -> ());
      assert (not (Sys.file_exists destination));
      assert (In_channel.with_open_bin owned In_channel.input_all = "keep"))

module Http = League_api__Http
module Error = League_api__Error

let expect_limit f =
  match f () with
  | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
  | _ -> failwith "Expected request to exceed budget"

let () =
  let time = ref 100 in
  let now () = !time in
  let auth = Http.auth ~bind_address:"127.0.0.1" in
  let auth =
    {
      auth with
      token = Http.digest "fixture";
      reads = { auth.reads with now };
      writes = { auth.writes with now };
    }
  in
  let send method_ () =
    Http.authorize auth
      (Dream.request ~method_
         ~headers:[ ("Authorization", "Bearer fixture") ]
         "")
  in
  let exhaust f n =
    for _ = 1 to n do
      f ()
    done;
    expect_limit f
  in
  exhaust (send `GET) 240;
  exhaust (send `POST) 90;
  time := 110;
  exhaust (send `PATCH) 90;
  send `GET ()

let () =
  let split first_room second_room =
    League_api__Expansion.completion_possible ~first_slots:1 ~second_slots:1
      ~first_room ~second_room [ 1; 3 ]
  in
  assert (not (split 2 2));
  assert (split 1 3)
