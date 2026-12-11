open Db

let private_headers = [ ("Cache-Control", "private, no-store") ]
let public_cache = "public, max-age=0, s-maxage=5, must-revalidate"

let json ?(status = `OK) value =
  Dream.json ~status ~headers:private_headers (Json.to_string value)

let handle_error f req =
  Lwt.catch
    (fun () -> f req)
    (function
      | Error.Api error ->
          Dream.json ~status:error.status
            ~headers:(private_headers @ error.headers)
            (Json.to_string (Json.obj [ ("error", Error.json error) ]))
      | Lwt.Canceled -> Lwt.fail Lwt.Canceled
      | exception_ ->
          Dream.error (fun log ->
              log "API request failed: %s" (Printexc.to_string exception_));
          let error =
            Error.make `Internal_Server_Error "INTERNAL_ERROR"
              "An unexpected error occurred."
          in
          json ~status:error.status (Json.obj [ ("error", Error.json error) ]))

let client req =
  let address = Dream.client req in
  let address =
    match String.rindex_opt address ':' with
    | Some colon
      when String.contains address '.' || String.starts_with ~prefix:"[" address
      ->
        String.sub address 0 colon
    | _ -> address
  in
  if
    Sys.getenv_opt "TRUST_CLOUDFLARE" = Some "1"
    && List.mem address [ "127.0.0.1"; "[::1]" ]
  then Option.value (Dream.header req "CF-Connecting-IP") ~default:address
  else address

type buckets = {
  salt : int;
  slots : (int * int) array;
  limit : int;
  seconds : int;
}

let buckets ~limit ~seconds =
  {
    salt = Random.State.(bits (make_self_init ()));
    slots = Array.make 4096 (0, 0);
    limit;
    seconds;
  }

let rate_limited delay =
  Error.raise
    ~headers:[ ("Retry-After", string_of_int delay) ]
    `Too_Many_Requests "RATE_LIMITED"
    "Too many requests. Retry after the indicated delay."

let limit buckets key =
  let now = int_of_float (Unix.gettimeofday ()) in
  let window = now / buckets.seconds in
  let index =
    Hashtbl.seeded_hash buckets.salt key mod Array.length buckets.slots
  in
  let previous, count = buckets.slots.(index) in
  let count = if window = previous then count else 0 in
  if count >= buckets.limit then
    rate_limited (buckets.seconds - (now mod buckets.seconds));
  buckets.slots.(index) <- (window, count + 1)

type cache_entry = { body : string; etag : string; expires : float }

type cache = {
  values : (string, cache_entry) Hashtbl.t;
  pending : (string, cache_entry Lwt.t) Hashtbl.t;
  mutable generation : int;
}

let cache () =
  { values = Hashtbl.create 256; pending = Hashtbl.create 32; generation = 0 }

let invalidate cache =
  cache.generation <- cache.generation + 1;
  Hashtbl.clear cache.values;
  Hashtbl.clear cache.pending

let store cache key entry =
  if Hashtbl.length cache.values >= 256 then (
    Hashtbl.filter_map_inplace
      (fun _ entry ->
        if entry.expires > Unix.gettimeofday () then Some entry else None)
      cache.values;
    if Hashtbl.length cache.values >= 256 then
      Hashtbl.to_seq_keys cache.values
      |> Seq.take 1
      |> Seq.iter (Hashtbl.remove cache.values));
  Hashtbl.replace cache.values key entry

let cached cache key produce =
  match Hashtbl.find_opt cache.values key with
  | Some entry when entry.expires > Unix.gettimeofday () -> Lwt.return entry
  | _ -> (
      match Hashtbl.find_opt cache.pending key with
      | Some pending -> Lwt.protected pending
      | None ->
          if Hashtbl.length cache.pending >= 128 then rate_limited 1;
          let generation = cache.generation in
          let pending, wake = Lwt.wait () in
          Hashtbl.add cache.pending key pending;
          Lwt.async (fun () ->
              let* result =
                Lwt.catch
                  (fun () ->
                    let+ value = produce () in
                    let body = Json.to_string value in
                    let etag = Digestif.SHA256.(digest_string body |> to_hex) in
                    Ok
                      {
                        body;
                        etag = "\"" ^ etag ^ "\"";
                        expires = Unix.gettimeofday () +. 2.;
                      })
                  (fun error -> Lwt.return (Error error))
              in
              if cache.generation = generation then (
                Hashtbl.remove cache.pending key;
                Result.iter (store cache key) result);
              Lwt.wakeup_later_result wake result;
              Lwt.return_unit);
          Lwt.protected pending)

let matches etag header =
  String.split_on_char ',' header
  |> List.exists (fun value ->
      let value = String.trim value in
      value = "*" || value = etag || value = "W/" ^ etag)

let key req names =
  let queries = Dream.all_queries req |> List.sort compare in
  List.iter
    (fun (key, _) ->
      if not (List.mem key names) then
        Error.invalid ("Unknown query parameter " ^ key ^ "."))
    queries;
  (String.split_on_char '?' (Dream.target req) |> List.hd, queries)

let public cache rate names produce req =
  if String.length (Dream.target req) > 2048 then
    Error.invalid "The request URL is too long.";
  Option.iter (fun buckets -> limit buckets (client req)) rate;
  let key = Marshal.to_string (key req names) [] in
  let* entry =
    cached cache key (fun () ->
        Dream.sql req (fun db -> transaction db (fun db -> produce db req)))
  in
  let headers = [ ("Cache-Control", public_cache); ("ETag", entry.etag) ] in
  if List.exists (matches entry.etag) (Dream.headers req "If-None-Match") then
    Dream.empty ~headers `Not_Modified
  else Dream.json ~headers entry.body

let bounded_body req =
  let stream = Dream.body_stream req in
  let buffer = Buffer.create 512 in
  let rec read () =
    let* chunk = Dream.read stream in
    match chunk with
    | None -> Lwt.return (Buffer.contents buffer)
    | Some chunk ->
        if Buffer.length buffer + String.length chunk > 65536 then
          Error.raise `Payload_Too_Large "PAYLOAD_TOO_LARGE"
            "The request body exceeds 64 KiB.";
        Buffer.add_string buffer chunk;
        read ()
  in
  read ()

let body req =
  let* text = bounded_body req in
  try Lwt.return (Json.parse text)
  with Yojson.Json_error _ ->
    Error.invalid "The request body must be valid JSON."

let admin_token () =
  match Sys.getenv_opt "CREDENTIALS_DIRECTORY" with
  | Some dir when Sys.file_exists (Filename.concat dir "admin-token") ->
      Some
        (In_channel.with_open_bin
           (Filename.concat dir "admin-token")
           In_channel.input_all
        |> String.trim)
  | _ -> Sys.getenv_opt "ADMIN_TOKEN"

let auth_equal a b =
  if String.length a <> String.length b then false
  else
    let diff = ref 0 in
    for i = 0 to String.length a - 1 do
      diff := !diff lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !diff = 0

type auth = {
  token : string option;
  failures : buckets;
  writes : buckets;
  reads : buckets;
}

let auth () =
  {
    token = admin_token ();
    failures = buckets ~limit:10 ~seconds:10;
    writes = buckets ~limit:90 ~seconds:10;
    reads = buckets ~limit:240 ~seconds:10;
  }

let authorize auth req =
  let ip = client req in
  match auth.token with
  | None | Some "" -> Error.not_found "This route is unavailable."
  | Some token ->
      let submitted =
        Dream.header req "Authorization" |> Option.value ~default:""
      in
      if not (auth_equal submitted ("Bearer " ^ token)) then (
        limit auth.failures ip;
        Error.raise
          ~headers:[ ("WWW-Authenticate", "Bearer") ]
          `Unauthorized "UNAUTHORIZED"
          "A valid League Office token is required.");
      limit (if Dream.method_ req = `GET then auth.reads else auth.writes) ip
