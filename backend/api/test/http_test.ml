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
