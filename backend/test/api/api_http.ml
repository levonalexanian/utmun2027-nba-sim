open Lwt.Syntax
open Harness
open Api_json

let migrations = Filename.concat (Sys.getcwd ()) "backend/migrations"
let token = "nba-api-rehearsal-fixture-token-for-http"

type t = {
  server : Server.t;
  db_path : string;
  snapshot_dir : string;
  mutable operator : int;
}

type reply = { value : Api_json.t; response : Fetch.response }

let header reply name = Fetch.header reply.response name
let origin t = t.server.Server.origin
let log t = Server.log t.server
let stop t = Lwt.map ignore (Server.stop t.server)
let database t use = Database.with_db t.db_path use

let serve ?(migrations_dir = migrations) ~executable ~db_path ~snapshot_dir () =
  let set key value = (key, Some value) in
  let* server =
    Server.launch executable
      [
        set "STATIC_DIR" "";
        set "ADMIN_TOKEN" ("  " ^ token ^ "  ");
        set "CREDENTIALS_DIRECTORY" "";
        set "BIND_ADDRESS" "127.0.0.1";
        set "DB_PATH" db_path;
        set "MIGRATIONS_DIR" migrations_dir;
        set "SNAPSHOT_DIR" snapshot_dir;
        set "SNAPSHOT_LIMIT" "8";
        set "APP_ENV" "development";
        set "TRUST_CLOUDFLARE" "1";
        set "TMPDIR" (Filename.dirname db_path);
        set "REQUEST_LOG" "0";
      ]
  in
  Lwt.return { server; db_path; snapshot_dir; operator = 0 }

let merge headers overrides =
  List.fold_left
    (fun merged (key, value) ->
      List.filter
        (fun (existing, _) ->
          String.lowercase_ascii existing <> String.lowercase_ascii key)
        merged
      @ [ (key, value) ])
    headers overrides

let json_type = Expect.regexp ~caseless:true {|^application/json(?:;|$)|}
let etag_pattern = Expect.regexp {|^"[0-9a-f]{64}"$|}
let meth_name = Cohttp.Code.string_of_method

let call t ?meth ?body ?raw ?chunks ?(admin = false) ?(code = 200)
    ?(headers = []) path =
  let payload =
    match (raw, body) with
    | Some raw, _ -> Some raw
    | None, Some body -> Some (Yojson.Safe.to_string body)
    | None, None -> None
  in
  let has_payload = Option.is_some payload || Option.is_some chunks in
  let meth =
    match meth with
    | Some meth -> meth
    | None -> if has_payload then `POST else `GET
  in
  let request_headers =
    merge
      ((if admin then Fetch.bearer token else [])
      @ if has_payload then [ ("Content-Type", "application/json") ] else [])
      headers
  in
  let* response =
    Fetch.request ~meth ~headers:request_headers ?body:payload ?chunks
      ~timeout:20.
      (origin t ^ "/api" ^ path)
  in
  let text = response.body in
  if response.status <> code then
    Expect.fail "%s %s expected %d, got %d %s" (meth_name meth) path code
      response.status
      (String.sub text 0 (min 1200 (String.length text)));
  if text <> "" then
    Expect.matching ~what:"content-type" json_type
      (Option.value (Fetch.header response "content-type") ~default:"");
  let value = if text = "" then null else Fetch.json response in
  if code >= 400 then begin
    let error = value $ "error" in
    (match error $ "message" with
    | `String _ -> ()
    | other ->
        Expect.fail "Expected a string error message, got %s" (show other));
    (match error $ "code" with
    | `String _ -> ()
    | other -> Expect.fail "Expected a string error code, got %s" (show other));
    match error $ "details" with
    | `Assoc _ | `Null -> ()
    | other -> Expect.fail "Expected object error details, got %s" (show other)
  end;
  let cache = Fetch.header response "cache-control" in
  if
    String.starts_with ~prefix:"/admin/" path || code >= 400 || path = "/health"
  then Expect.string_opt ~what:"cache-control" (Some "private, no-store") cache
  else begin
    Expect.string_opt ~what:"cache-control"
      (Some "public, max-age=0, s-maxage=5, must-revalidate") cache;
    Expect.matching ~what:"etag" etag_pattern
      (Option.value (Fetch.header response "etag") ~default:"")
  end;
  Lwt.return { value; response }

let get t path = Lwt.map (fun reply -> reply.value) (call t path)

let admin t path =
  Lwt.map (fun reply -> reply.value) (call t ~admin:true ("/admin" ^ path))

let write t ?(code = 200) ?(meth = `POST) path body =
  let headers =
    [
      ( "CF-Connecting-IP",
        Printf.sprintf "198.51.100.%d" (1 + (t.operator mod 16)) );
    ]
  in
  t.operator <- t.operator + 1;
  Lwt.map
    (fun reply -> reply.value)
    (call t ~admin:true ~body ~code ~meth ~headers ("/admin" ^ path))

let advance t ?code phase =
  let* status = call t "/status" in
  write t ?code "/phase/advance"
    (o
       [
         ("confirmation", s "ADVANCE");
         ("expectedPhase", s phase);
         ("expectedSeasonYear", status.value $ "seasonYear");
       ])

let dump t =
  Fetch.request ~headers:(Fetch.bearer token) ~timeout:40.
    (origin t ^ "/api/admin/dump")

type stream = {
  socket : Lwt_unix.file_descr;
  head : Fetch.response;
  mutable pending : string;
}

let read_some socket =
  let chunk = Bytes.create 65536 in
  let* count = Lwt_unix.read socket chunk 0 65536 in
  Lwt.return (Bytes.sub_string chunk 0 count)

let open_dump t =
  let uri = Uri.of_string (origin t) in
  let host = Option.get (Uri.host uri) and port = Option.get (Uri.port uri) in
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  let* () =
    Lwt_unix.connect socket
      (Unix.ADDR_INET (Unix.inet_addr_of_string host, port))
  in
  let request =
    Printf.sprintf
      "GET /api/admin/dump HTTP/1.1\r\n\
       Host: %s:%d\r\n\
       Authorization: Bearer %s\r\n\
       Connection: close\r\n\
       \r\n"
      host port token
  in
  let* _ = Lwt_unix.write_string socket request 0 (String.length request) in
  let terminator = Re.compile (Re.str "\r\n\r\n") in
  let rec head received =
    if Expect.matches terminator received then
      let _, response = Fetch.parse_head received in
      Lwt.return
        { socket; head = { response with body = "" }; pending = response.body }
    else
      let* more = read_some socket in
      if more = "" then Expect.fail "Dump closed before its response head"
      else head (received ^ more)
  in
  head ""

let read_dump stream =
  if stream.pending <> "" then begin
    let chunk = stream.pending in
    stream.pending <- "";
    Lwt.return chunk
  end
  else read_some stream.socket

let close_dump stream = Lwt_unix.close stream.socket
