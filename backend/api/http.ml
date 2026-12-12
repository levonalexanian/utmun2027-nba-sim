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

let ip value =
  try Some (Unix.inet_addr_of_string value |> Unix.string_of_inet_addr)
  with Failure _ -> None

let resolve_client req =
  let client = Dream.client req in
  let address =
    match String.rindex_opt client ':' with
    | Some colon ->
        ip (String.sub client 0 colon) |> Option.value ~default:client
    | None -> client
  in
  if
    Sys.getenv_opt "TRUST_CLOUDFLARE" = Some "1"
    && List.mem address [ "127.0.0.1"; "::1" ]
  then
    Dream.header req "CF-Connecting-IP"
    |> Fun.flip Option.bind ip
    |> Option.value ~default:address
  else address

let client_ip = Dream.new_field ~name:"client_ip" ()

let client req =
  match Dream.field req client_ip with
  | Some value -> value
  | None ->
      let value = resolve_client req in
      Dream.set_field req client_ip value;
      value

type buckets = {
  counts : (string, int) Hashtbl.t;
  mutable window : int;
  limit : int;
  seconds : int;
  now : unit -> int;
}

let buckets ?(now = fun () -> int_of_float (Unix.gettimeofday ())) ~limit
    ~seconds () =
  { counts = Hashtbl.create 64; window = 0; limit; seconds; now }

let public_budget ?now () = buckets ?now ~limit:600 ~seconds:10 ()

let rate_limited delay =
  Error.raise
    ~headers:[ ("Retry-After", string_of_int delay) ]
    `Too_Many_Requests "RATE_LIMITED"
    "Too many requests. Retry after the indicated delay."

let limit buckets key =
  let now = buckets.now () in
  let window = now / buckets.seconds in
  if window <> buckets.window then (
    Hashtbl.clear buckets.counts;
    buckets.window <- window);
  let delay = buckets.seconds - (now mod buckets.seconds) in
  let count =
    match Hashtbl.find_opt buckets.counts key with
    | Some count -> count
    | None when Hashtbl.length buckets.counts >= 8192 -> rate_limited delay
    | None -> 0
  in
  if count >= buckets.limit then rate_limited delay;
  Hashtbl.replace buckets.counts key (count + 1)

type cache_entry = { body : string; etag : string; expires : float }
type cache_key = string * (string * string) list

type cache = {
  values : (cache_key, cache_entry) Hashtbl.t;
  pending : (cache_key, cache_entry Lwt.t) Hashtbl.t;
  pending_by_ip : (string, int) Hashtbl.t;
  mutable active : int;
  mutable fills : int;
  mutable generation : int;
}

let cache () =
  {
    values = Hashtbl.create 256;
    pending = Hashtbl.create 32;
    pending_by_ip = Hashtbl.create 32;
    active = 0;
    fills = 0;
    generation = 0;
  }

let invalidate cache =
  cache.generation <- cache.generation + 1;
  Hashtbl.clear cache.values;
  Hashtbl.clear cache.pending

let store cache key entry =
  if Hashtbl.length cache.values >= 256 then (
    let now = Unix.gettimeofday () in
    let earliest = ref None in
    Hashtbl.filter_map_inplace
      (fun key entry ->
        if entry.expires <= now then None
        else (
          (match !earliest with
          | Some (_, expires) when expires <= entry.expires -> ()
          | _ -> earliest := Some (key, entry.expires));
          Some entry))
      cache.values;
    if Hashtbl.length cache.values >= 256 then
      Option.iter (fun (key, _) -> Hashtbl.remove cache.values key) !earliest);
  Hashtbl.replace cache.values key entry

let fill cache key produce =
  match Hashtbl.find_opt cache.pending key with
  | Some pending -> pending
  | None ->
      if cache.fills >= 128 then rate_limited 1;
      cache.fills <- cache.fills + 1;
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
                    expires = Unix.gettimeofday () +. 30.;
                  })
              (fun error -> Lwt.return (Error error))
          in
          cache.fills <- cache.fills - 1;
          if cache.generation = generation then (
            Hashtbl.remove cache.pending key;
            Result.iter (store cache key) result);
          Lwt.wakeup_later_result wake result;
          Lwt.return_unit);
      pending

let cached cache ip key produce =
  match Hashtbl.find_opt cache.values key with
  | Some entry when entry.expires > Unix.gettimeofday () -> Lwt.return entry
  | _ ->
      let in_flight =
        Hashtbl.find_opt cache.pending_by_ip ip |> Option.value ~default:0
      in
      if cache.active >= 128 || in_flight >= 32 then rate_limited 1;
      cache.active <- cache.active + 1;
      Hashtbl.replace cache.pending_by_ip ip (in_flight + 1);
      Lwt.finalize
        (fun () -> Lwt.protected (fill cache key produce))
        (fun () ->
          cache.active <- cache.active - 1;
          (match Hashtbl.find cache.pending_by_ip ip with
          | 1 -> Hashtbl.remove cache.pending_by_ip ip
          | count -> Hashtbl.replace cache.pending_by_ip ip (count - 1));
          Lwt.return_unit)

let matches etag header =
  let header = String.trim header in
  let n = String.length header in
  let rec find i =
    if i >= n then false
    else
      match header.[i] with
      | ' ' | '\t' | ',' -> find (i + 1)
      | 'W' when i + 1 < n && header.[i + 1] = '/' -> tag (i + 2)
      | '"' -> tag i
      | _ -> false
  and tag i =
    i < n
    && header.[i] = '"'
    &&
    match String.index_from_opt header (i + 1) '"' with
    | None -> false
    | Some last ->
        let rec after j =
          if j = n || header.[j] = ',' then
            String.sub header i (last - i + 1) = etag || find (j + 1)
          else (header.[j] = ' ' || header.[j] = '\t') && after (j + 1)
        in
        after (last + 1)
  in
  header = "*" || find 0

let without_head_body handler req =
  let* response = handler req in
  if Dream.method_ req <> `HEAD then Lwt.return response
  else
    let+ body = Dream.body response in
    Dream.set_body response "";
    Dream.set_header response "Content-Length"
      (string_of_int (String.length body));
    response

let check_target req =
  if String.length (Dream.target req) > 2048 then
    Error.invalid "The request URL is too long."

let validate_queries req names =
  let pairs = Dream.all_queries req in
  let seen = Hashtbl.create (List.length names) in
  List.iter
    (fun (key, value) ->
      if not (String.is_valid_utf_8 key && String.is_valid_utf_8 value) then
        Error.invalid "Query parameters must be valid UTF-8.";
      if not (List.mem key names) then
        Error.invalid ~field:key ("Unknown query parameter " ^ key ^ ".");
      if Hashtbl.mem seen key then
        Error.invalid ~field:key (key ^ " must occur once.");
      Hashtbl.add seen key ())
    pairs;
  Dream.set_field req Input.parameters pairs

let public cache produce req =
  let ip = client req in
  let path, _ = Dream.split_target (Dream.target req) in
  let key = (path, List.sort compare (Input.queries req)) in
  let* entry =
    cached cache ip key (fun () ->
        Db.read req (fun db -> transaction db (fun db -> produce db req)))
  in
  let headers = [ ("Cache-Control", public_cache); ("ETag", entry.etag) ] in
  if matches entry.etag (String.concat "," (Dream.headers req "If-None-Match"))
  then
    Dream.empty
      ~headers:
        (("Content-Length", string_of_int (String.length entry.body)) :: headers)
      `Not_Modified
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
  let media_type =
    Dream.header req "Content-Type"
    |> Option.map (fun value ->
        let name =
          String.sub value 0
            (Option.value ~default:(String.length value)
               (String.index_opt value ';'))
        in
        String.lowercase_ascii (String.trim name))
  in
  if media_type <> Some "application/json" then
    Error.raise `Unsupported_Media_Type "UNSUPPORTED_MEDIA_TYPE"
      "Send a request body with Content-Type application/json.";
  let* text = bounded_body req in
  let invalid () = Error.invalid "The request body must be valid UTF-8 JSON." in
  if (not (String.is_valid_utf_8 text)) || String.contains text '\000' then
    invalid ();
  (* SQLite rejects Yojson extensions while Yojson preserves duplicate object members. *)
  let* valid =
    Db.read req (fun db ->
        scalar_int db "SELECT json_valid(?) AS value" [ Db.text text ])
  in
  if valid <> 1 then invalid ();
  let value = try Json.parse text with Yojson.Json_error _ -> invalid () in
  if not (Json.valid_utf8 value) then invalid ();
  Lwt.return value

let admin_token () =
  (match Sys.getenv_opt "CREDENTIALS_DIRECTORY" with
    | Some dir
      when dir <> "" && Sys.file_exists (Filename.concat dir "admin-token") ->
        Some
          (In_channel.with_open_bin
             (Filename.concat dir "admin-token")
             In_channel.input_all)
    | _ -> Sys.getenv_opt "ADMIN_TOKEN")
  |> Option.map String.trim

let digest = Digestif.SHA256.digest_string

type auth = {
  token : Digestif.SHA256.t;
  failures : buckets;
  writes : buckets;
  reads : buckets;
}

let auth ~bind_address =
  let token = admin_token () in
  let production =
    Sys.getenv_opt "APP_ENV" = Some "production"
    || Sys.getenv_opt "CREDENTIALS_DIRECTORY" |> Option.value ~default:"" <> ""
  in
  let loopback =
    match ip bind_address with
    | Some address ->
        address = "::1" || String.starts_with ~prefix:"127." address
    | None -> false
  in
  let usable token =
    String.length token >= 32
    && String.for_all
         (function
           | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '.' | '_' | '~' | '-' ->
               true
           | _ -> false)
         token
  in
  let token =
    match token with
    | Some value when usable value -> value
    | _ when production ->
        failwith
          "Production ADMIN_TOKEN must have at least 32 characters using \
           URL-safe ASCII."
    | _ when not loopback ->
        failwith
          "A non-loopback listener requires an explicit ADMIN_TOKEN of at \
           least 32 URL-safe ASCII characters."
    | Some value when value <> "" -> value
    | _ -> "dev"
  in
  {
    token = digest token;
    failures = buckets ~limit:10 ~seconds:10 ();
    writes = buckets ~limit:90 ~seconds:10 ();
    reads = buckets ~limit:240 ~seconds:10 ();
  }

let authorize auth req =
  let ip = client req in
  let submitted =
    match Dream.headers req "Authorization" with
    | [ value ]
      when String.length value > 7
           && String.lowercase_ascii (String.sub value 0 7) = "bearer " ->
        let rec skip i =
          if i < String.length value && value.[i] = ' ' then skip (i + 1) else i
        in
        let start = skip 7 in
        String.sub value start (String.length value - start)
    | _ -> ""
  in
  if not (Digestif.SHA256.equal (digest submitted) auth.token) then (
    limit auth.failures ip;
    Error.raise
      ~headers:[ ("WWW-Authenticate", "Bearer") ]
      `Unauthorized "UNAUTHORIZED" "A valid League Office token is required.");
  limit (if Dream.method_ req = `GET then auth.reads else auth.writes) ip
