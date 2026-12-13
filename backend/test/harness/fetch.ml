open Lwt.Syntax

type response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

let header response name =
  List.assoc_opt (String.lowercase_ascii name) response.headers

let request ?(meth = `GET) ?(headers = []) ?body ?chunks ?(timeout = 10.) url =
  let body, chunked =
    match chunks with
    | Some chunks ->
        (Some (Cohttp_lwt.Body.of_stream (Lwt_stream.of_list chunks)), Some true)
    | None -> (Option.map Cohttp_lwt.Body.of_string body, None)
  in
  let call =
    let* response, body =
      Cohttp_lwt_unix.Client.call
        ~headers:(Cohttp.Header.of_list headers)
        ?body ?chunked meth (Uri.of_string url)
    in
    let* text = Cohttp_lwt.Body.to_string body in
    Lwt.return
      {
        status = Cohttp.Code.code_of_status (Cohttp.Response.status response);
        headers =
          Cohttp.Response.headers response
          |> Cohttp.Header.to_list
          |> List.map (fun (key, value) -> (String.lowercase_ascii key, value));
        body = text;
      }
  in
  Lwt.pick
    [
      call;
      (let* () = Lwt_unix.sleep timeout in
       Expect.fail "%s timed out after %.1fs" url timeout);
    ]

let json response =
  try Yojson.Safe.from_string response.body
  with Yojson.Json_error message ->
    Expect.fail "Expected JSON, got %S (%s)" response.body message

let error_code response =
  Yojson.Safe.Util.(
    json response |> member "error" |> member "code" |> to_string)

let bearer token = [ ("Authorization", "Bearer " ^ token) ]
let json_body headers = ("Content-Type", "application/json") :: headers

let raw ?(meth = "GET") ?(timeout = 5.) origin target =
  let uri = Uri.of_string origin in
  let host = Option.get (Uri.host uri) and port = Option.get (Uri.port uri) in
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  let exchange =
    let* () =
      Lwt_unix.connect socket
        (Unix.ADDR_INET (Unix.inet_addr_of_string host, port))
    in
    let request =
      Printf.sprintf
        "%s %s HTTP/1.1\r\nHost: %s:%d\r\nConnection: close\r\n\r\n" meth target
        host port
    in
    let* _ = Lwt_unix.write_string socket request 0 (String.length request) in
    let buffer = Buffer.create 1024 and chunk = Bytes.create 4096 in
    let rec read () =
      let* count = Lwt_unix.read socket chunk 0 4096 in
      if count = 0 then Lwt.return (Buffer.contents buffer)
      else begin
        Buffer.add_subbytes buffer chunk 0 count;
        read ()
      end
    in
    read ()
  in
  Lwt.finalize
    (fun () ->
      Lwt.pick
        [
          exchange;
          (let* () = Lwt_unix.sleep timeout in
           Expect.fail "%s %s timed out" meth target);
        ])
    (fun () -> Lwt_unix.close socket)

let parse_head bytes =
  let stop =
    match Re.exec_opt (Re.compile (Re.str "\r\n\r\n")) bytes with
    | Some group -> Re.Group.start group 0
    | None -> Expect.fail "Expected a complete HTTP response head"
  in
  let lines =
    String.split_on_char '\n' (String.sub bytes 0 stop) |> List.map String.trim
  in
  let status =
    match String.split_on_char ' ' (List.hd lines) with
    | _ :: code :: _ -> int_of_string code
    | _ -> Expect.fail "Malformed status line"
  in
  let headers =
    List.tl lines
    |> List.filter_map (fun line ->
        match String.index_opt line ':' with
        | Some i ->
            Some
              ( String.lowercase_ascii (String.sub line 0 i),
                String.trim
                  (String.sub line (i + 1) (String.length line - i - 1)) )
        | None -> None)
  in
  ( stop,
    {
      status;
      headers;
      body = String.sub bytes (stop + 4) (String.length bytes - stop - 4);
    } )
