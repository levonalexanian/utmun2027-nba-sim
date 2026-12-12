module Http = League_api__Http
module Error = League_api__Error

let () =
  let now = ref 100 in
  let buckets = Http.buckets ~now:(fun () -> !now) ~limit:10 ~seconds:10 () in
  for _ = 1 to 10 do
    Http.limit buckets "192.0.2.10"
  done;
  now := 107;
  (try
     Http.limit buckets "192.0.2.10";
     failwith "The eleventh request exceeded its budget"
   with Error.Api error ->
     assert (error.status = `Too_Many_Requests);
     assert (List.assoc "Retry-After" error.headers = "3"));
  Http.limit buckets "192.0.2.11";
  now := 110;
  for _ = 1 to 10 do
    Http.limit buckets "192.0.2.10"
  done

let () =
  let cache = Http.cache () in
  let ip = "192.0.2.10" in
  let source, finish = Lwt.wait () in
  let loads = ref 0 in
  let request ip key =
    Http.cached cache ip (key, []) (fun () ->
        incr loads;
        source)
  in
  let waiters = List.init 32 (fun _ -> request ip "/standings") in
  assert (!loads = 1);
  (match request ip "/standings" with
  | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
  | _ -> failwith "Cache accepted a thirty-third waiter from one client");
  let total_waiters =
    List.concat_map
      (fun other_ip -> List.init 32 (fun _ -> request other_ip "/standings"))
      [ "192.0.2.11"; "192.0.2.12"; "192.0.2.13" ]
  in
  (match request "192.0.2.14" "/standings" with
  | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
  | _ -> failwith "Cache accepted more than 128 waiters");
  let canceled = List.hd waiters in
  Lwt.cancel canceled;
  assert (Lwt.state canceled = Lwt.Fail Lwt.Canceled);
  let replacement = request ip "/standings" in
  assert (!loads = 1);
  Lwt.wakeup_later finish `Null;
  Lwt_main.run
    (Lwt.join
       (List.map (Lwt.map ignore)
          (replacement :: (List.tl waiters @ total_waiters))));
  assert (cache.active = 0);
  assert (cache.fills = 0)

let () =
  let module Db = League_api__Db in
  let open Db in
  let path = Filename.temp_file "lease" ".db" in
  Fun.protect
    ~finally:(fun () -> Sys.remove path)
    (fun () ->
      let pool = pool path in
      let req = Dream.request "" in
      Dream.set_field req request_pool pool;
      Lwt_main.run
        (let* () =
           use req (fun db ->
               let* () = exec db "CREATE TEMP TABLE marker(id)" [] in
               let* () = exec db "ATTACH ':memory:' AS checkpoint" [] in
               Lwt.catch
                 (fun () ->
                   transaction db (fun db ->
                       let* () = exec db "ROLLBACK" [] in
                       Lwt.fail Exit))
                 (function
                   | Exit ->
                       assert (not (usable ()));
                       let* () = discard db "Nested cleanup" Exit in
                       exec db "DETACH DATABASE checkpoint" []
                   | error -> Lwt.fail error))
         in
         let* () =
           use req (fun db ->
               let* count =
                 scalar_int db
                   "SELECT count(*) AS value FROM sqlite_temp_schema WHERE \
                    name='marker'"
                   []
               in
               assert (count = 0);
               let+ time =
                 scalar db
                   ("SELECT " ^ timestamp "ms" ^ " AS value FROM (SELECT "
                   ^ Engine.Game_sql.milliseconds "?"
                   ^ " AS ms)")
                   [ text "2026-12-12 15:00:00.004" ]
               in
               assert (time = `String "2026-12-12T15:00:00.004Z"))
         in
         Pool.drain pool))
