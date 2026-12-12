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
     failwith "Limiter accepted an eleventh request in the same window"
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
  let waiters = List.init 256 (fun _ -> request ip "/standings") in
  assert (!loads = 1);
  let limited path =
    match request ip path with
    | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
    | _ -> failwith "Exceeded the cache budget"
  in
  limited "/standings";
  let total_waiters =
    List.init 7 (fun i -> List.init 256 (fun _ -> request ip (string_of_int i)))
    |> List.concat
  in
  assert (!loads = 8);
  limited "/other";
  let canceled = List.hd waiters in
  Lwt.cancel canceled;
  assert (Lwt.state canceled = Lwt.Fail Lwt.Canceled);
  let replacement = request ip "/standings" in
  assert (!loads = 8);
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

let limited work =
  match work () with
  | exception Error.Api error ->
      assert (error.status = `Too_Many_Requests);
      assert (List.assoc "Retry-After" error.headers = "3")
  | _ -> failwith "Exceeded budget without a rate limit"

let () =
  let now = ref 107 in
  let clock (b : Http.buckets) = { b with now = (fun () -> !now) } in
  let request method_ peer ip =
    let req =
      Dream.request ~method_
        ~headers:
          [ ("Authorization", "Bearer example"); ("CF-Connecting-IP", ip) ]
        ""
    in
    Dream.set_client req (peer ^ ":5000");
    req
  in
  let ip = "192.0.2.10" in
  let env =
    [ "TRUST_CLOUDFLARE"; "ADMIN_TOKEN"; "APP_ENV"; "CREDENTIALS_DIRECTORY" ]
    |> List.map (fun k -> (k, Option.value ~default:"" (Sys.getenv_opt k)))
  in
  Fun.protect
    ~finally:(fun () -> List.iter (fun (k, v) -> Unix.putenv k v) env)
    (fun () ->
      Unix.putenv "TRUST_CLOUDFLARE" "0";
      assert (Http.client (request `GET "127.0.0.1" ip) = "127.0.0.1");
      Unix.putenv "TRUST_CLOUDFLARE" "1";
      let local = request `GET "127.0.0.1" ip in
      assert (Http.client local = ip);
      assert (Http.client (request `GET "127.0.0.1" "invalid") = "127.0.0.1");
      assert (Http.client (request `GET "192.0.2.11" ip) = "192.0.2.11");
      Unix.putenv "CREDENTIALS_DIRECTORY" "";
      Unix.putenv "ADMIN_TOKEN" "example";
      Unix.putenv "APP_ENV" "development";
      let auth = Http.auth ~bind_address:"127.0.0.1" in
      let auth =
        {
          auth with
          reads = clock auth.reads;
          writes = clock auth.writes;
          failures = clock auth.failures;
        }
      in
      let public = Http.public_budget ~now:(fun () -> !now) () in
      let visit () = Http.limit public (Http.client local) in
      for _ = 1 to 1200 do
        visit ()
      done;
      limited visit;
      Http.limit public "192.0.2.11";
      let read () = Http.authorize auth local in
      let write () = Http.authorize auth (request `POST "127.0.0.1" ip) in
      for _ = 1 to 240 do
        read ()
      done;
      limited read;
      for _ = 1 to 90 do
        write ()
      done;
      limited write;
      List.iter
        (fun meth ->
          Http.authorize auth (request meth "127.0.0.1" "192.0.2.12"))
        [ `GET; `POST ];
      now := 110;
      visit ();
      read ();
      write ())

let drained (cache : Http.cache) =
  assert (cache.active = 0 && cache.fills = 0);
  assert (
    Hashtbl.length cache.pending = 0 && Hashtbl.length cache.pending_by_ip = 0)

let () =
  List.iter
    (fun old_first ->
      let cache = Http.cache () in
      let read f = Http.cached cache "ip" ("key", []) f in
      let old, finish_old = Lwt.wait () and fresh, finish_fresh = Lwt.wait () in
      let first = read (fun () -> old) in
      Http.invalidate cache;
      let second = read (fun () -> fresh) in
      let finish_old () = Lwt.wakeup finish_old (`Int 1) in
      let finish_fresh () = Lwt.wakeup finish_fresh (`Int 2) in
      if old_first then finish_old () else finish_fresh ();
      let hit () = read (fun () -> failwith "lost fresh fill") in
      let third = hit () in
      if old_first then finish_fresh () else finish_old ();
      assert ((Lwt_main.run first).body = "1");
      List.iter
        (fun read -> assert ((Lwt_main.run read).Http.body = "2"))
        [ second; third; hit () ];
      drained cache)
    [ true; false ]

let () =
  let cache = Http.cache () in
  let read ?(ip = "recovery") key f = Http.cached cache ip (key, []) f in
  let pending, finish = Lwt.wait () in
  for i = 1 to 128 do
    let ip = string_of_int ((i - 1) / 32) in
    Lwt.cancel (read ~ip (string_of_int i) (fun () -> pending))
  done;
  assert (cache.active = 0 && cache.fills = 128);
  (match read "extra" (fun () -> pending) with
  | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
  | _ -> failwith "Producer limit not enforced");
  Lwt.wakeup finish `Null;
  drained cache;
  let failed, reject = Lwt.wait () in
  let first = read "extra" (fun () -> failed) in
  let second = read "extra" (fun () -> assert false) in
  Lwt.wakeup_exn reject Exit;
  List.iter
    (fun waiter -> assert (Lwt.state waiter = Lwt.Fail Exit))
    [ first; second ];
  drained cache;
  let retry = Lwt_main.run (read "extra" (fun () -> Lwt.return (`Int 3))) in
  assert (retry.body = "3");
  assert (Lwt_main.run (read "extra" (fun () -> assert false)) = retry);
  drained cache

let () =
  List.iter
    (fun newest_first ->
      let now = ref 0. in
      let cache = Http.cache ~clock:(fun () -> !now) () in
      let loads = ref 0 in
      let get result =
        Http.cached cache "ip" ("/api/standings", []) (fun () ->
            incr loads;
            result)
      in
      let old, old_done = Lwt.wait () and fresh, fresh_done = Lwt.wait () in
      let prior = get old in
      Http.invalidate cache;
      let current = get fresh in
      let finish_old () = Lwt.wakeup old_done (`Int 1) in
      let finish_new () = Lwt.wakeup fresh_done (`Int 2) in
      if newest_first then finish_new () else finish_old ();
      let joined = get (Lwt.return `Null) in
      if newest_first then finish_old () else finish_new ();
      let check p s = assert ((Lwt_main.run p).Http.body = s) in
      check prior "1";
      check current "2";
      check joined "2";
      assert (
        cache.active = 0 && cache.fills = 0
        && Hashtbl.length cache.pending_by_ip = 0);
      for i = 1 to 300 do
        ignore
          (Lwt_main.run
             (Http.cached cache "ip"
                ("/api/players/" ^ string_of_int i, [])
                (fun () -> Lwt.return `Null)))
      done;
      now := 29.999;
      check (get (Lwt.return `Null)) "2";
      assert (!loads = 2);
      now := 30.;
      check (get (Lwt.return `Null)) "null";
      assert (!loads = 3))
    [ true; false ]

let () =
  let cache = Http.cache () in
  let source, finish = Lwt.wait () in
  let request ip key = Http.cached cache ip (key, []) (fun () -> source) in
  let limited ip =
    match request ip "extra" with
    | exception Error.Api error -> assert (error.status = `Too_Many_Requests)
    | _ -> failwith "Exceeded the producer limit"
  in
  let batch ip = List.init 32 (fun i -> request ip (ip ^ string_of_int i)) in
  let one = batch "a" in
  limited "a";
  let rest = batch "b" @ batch "c" @ batch "d" in
  limited "e";
  let shared = request "e" "a0" in
  assert (cache.fills = 128);
  Lwt.wakeup finish `Null;
  Lwt_main.run (Lwt.join (List.map (Lwt.map ignore) ((shared :: one) @ rest)));
  assert (cache.fills = 0 && cache.active = 0);
  assert (
    Http.select cache ("/api/popularity", [ ("offset", "4") ]) == cache.pages);
  assert (
    Http.select cache ("/api/leaders", [ ("stat", "AST") ]) == cache.panels)

let () =
  let key path args =
    let req = Dream.request "" in
    Dream.set_field req League_api__Input.parameters args;
    Http.cache_key path req
  in
  assert (
    key "/api/leaders" []
    = key "/api/leaders" [ ("stat", "PTS"); ("limit", "020") ]);
  assert (
    key "/api/popularity" []
    = key "/api/popularity" [ ("offset", "0"); ("limit", "50") ]);
  assert (
    key "/api/draft" [ ("year", "2027") ]
    = key "/api/draft" [ ("season", "02027") ]);
  assert (key "/api/players" [ ("pool", "ROSTER") ] <> key "/api/players" [])
