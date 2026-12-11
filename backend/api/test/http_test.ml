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
