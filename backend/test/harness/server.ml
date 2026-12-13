open Lwt.Syntax

let available_ports count =
  let sockets =
    List.init count (fun _ ->
        let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
        Lwt_unix.setsockopt socket Unix.SO_REUSEADDR false;
        socket)
  in
  Lwt.finalize
    (fun () ->
      Lwt_list.map_s
        (fun socket ->
          let* () =
            Lwt_unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
          in
          Lwt_unix.listen socket 1;
          match Lwt_unix.getsockname socket with
          | Unix.ADDR_INET (_, port) -> Lwt.return port
          | Unix.ADDR_UNIX _ -> Expect.fail "Expected an INET socket")
        sockets)
    (fun () -> Lwt_list.iter_p Lwt_unix.close sockets)

type t = {
  origin : string;
  process : Lwt_process.process_full;
  output : Buffer.t;
  closed : Unix.process_status Lwt.t;
  mutable stopping : string Lwt.t option;
}

let log server =
  let length = Buffer.length server.output in
  if length <= 48_000 then Buffer.contents server.output
  else Buffer.sub server.output (length - 48_000) 48_000

let running server =
  match server.process#state with
  | Lwt_process.Running -> true
  | Exited _ -> false

let env_array overrides =
  let base =
    Array.to_list (Unix.environment ())
    |> List.filter_map (fun entry ->
        match String.index_opt entry '=' with
        | Some i ->
            Some
              ( String.sub entry 0 i,
                String.sub entry (i + 1) (String.length entry - i - 1) )
        | None -> None)
  in
  List.fold_left
    (fun env (key, value) ->
      let env = List.remove_assoc key env in
      match value with Some value -> env @ [ (key, value) ] | None -> env)
    base overrides
  |> List.map (fun (key, value) -> key ^ "=" ^ value)
  |> Array.of_list

let spawn ?cwd ?port executable env =
  Unix.access executable [ Unix.X_OK ];
  let* port =
    match port with
    | Some port -> Lwt.return port
    | None ->
        Lwt.map (fun ports -> string_of_int (List.hd ports)) (available_ports 1)
  in
  let env = env_array (env @ [ ("PORT", Some port) ]) in
  let process =
    Lwt_process.open_process_full ?cwd ~env (executable, [| executable |])
  in
  let output = Buffer.create 4096 in
  let drain channel =
    let buffer = Bytes.create 4096 in
    let rec loop () =
      let* count =
        Lwt.catch
          (fun () -> Lwt_io.read_into channel buffer 0 4096)
          (fun _ -> Lwt.return 0)
      in
      if count = 0 then Lwt.return_unit
      else begin
        Buffer.add_subbytes output buffer 0 count;
        loop ()
      end
    in
    loop ()
  in
  let* () = Lwt_io.close process#stdin in
  let readers = Lwt.join [ drain process#stdout; drain process#stderr ] in
  let closed =
    let* status = process#status in
    let* () = readers in
    Lwt.return status
  in
  Lwt.return
    {
      origin = "http://127.0.0.1:" ^ port;
      process;
      output;
      closed;
      stopping = None;
    }

let wait_for_exit server seconds =
  Lwt.pick
    [
      Lwt.map Option.some (Lwt.protected server.closed);
      Lwt.map (fun () -> None) (Lwt_unix.sleep seconds);
    ]

let stop server =
  match server.stopping with
  | Some stopping -> stopping
  | None ->
      let stopping =
        let kill signal =
          if running server then
            try server.process#kill signal with Unix.Unix_error _ -> ()
        in
        kill Sys.sigterm;
        let* first = wait_for_exit server 1. in
        let* () =
          match first with
          | Some _ -> Lwt.return_unit
          | None -> (
              kill Sys.sigkill;
              let* second = wait_for_exit server 2. in
              match second with
              | Some _ -> Lwt.return_unit
              | None -> Expect.fail "Backend failed to stop: %s" (log server))
        in
        Lwt.return (log server)
      in
      server.stopping <- Some stopping;
      stopping

let wait server check =
  let deadline = Unix.gettimeofday () +. 12. in
  let rec loop () =
    if running server && Unix.gettimeofday () < deadline then
      let* ok = check () in
      if ok && running server then Lwt.return_unit
      else
        let* () = Lwt_unix.sleep 0.025 in
        loop ()
    else Expect.fail "Backend did not become ready: %s" (log server)
  in
  loop ()

let ready server =
  wait server (fun () ->
      Lwt.catch
        (fun () ->
          let* health =
            Fetch.request ~timeout:0.25 (server.origin ^ "/api/health")
          in
          Lwt.return
            (health.status = 200
            && Yojson.Safe.Util.(Fetch.json health |> member "status")
               = `String "ok"))
        (fun _ -> Lwt.return false))

let wait_for_log server regexp =
  wait server (fun () -> Lwt.return (Expect.matches regexp (log server)))

let address_in_use =
  Expect.regexp ~caseless:true "address already in use|EADDRINUSE"

let launch ?cwd ?(attempts = 3) executable env =
  let rec attempt remaining =
    if remaining = 0 then Expect.fail "Backend could not bind an available port"
    else
      let* server = spawn ?cwd executable env in
      Lwt.catch
        (fun () ->
          let* () = ready server in
          Lwt.return server)
        (fun error ->
          let* log = stop server in
          if Expect.matches address_in_use log then attempt (remaining - 1)
          else Lwt.reraise error)
  in
  attempt attempts

let status_code = function
  | Unix.WEXITED code -> (Some code, None)
  | Unix.WSIGNALED signal -> (None, Some signal)
  | Unix.WSTOPPED signal -> (None, Some signal)
