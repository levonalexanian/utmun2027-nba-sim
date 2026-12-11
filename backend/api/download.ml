open Db

let filename () =
  let t = Unix.gmtime (Unix.time ()) in
  Printf.sprintf "nba-sim-%04d%02d%02dT%02d%02d%02dZ.db" (t.tm_year + 1900)
    (t.tm_mon + 1) t.tm_mday t.tm_hour t.tm_min t.tm_sec

let retry_delay = 30
let write_timeout = 15.

let handler office =
  let active = ref false in
  let next_at = ref 0. in
  fun _req ->
    let current = Unix.gettimeofday () in
    if !active then Http.rate_limited retry_delay;
    if current < !next_at then
      Http.rate_limited (int_of_float (ceil (!next_at -. current)));
    let path = Filename.temp_file "nba-sim-" ".db" in
    active := true;
    next_at := current +. float_of_int retry_delay;
    let cleanup () =
      active := false;
      (try Sys.remove path with Sys_error _ -> ());
      Lwt.return_unit
    in
    Lwt.catch
      (fun () ->
        let* () =
          Lwt_preemptive.detach (Office.vacuum office.Office.db_path) path
        in
        Dream.stream
          ~headers:
            (("Content-Type", "application/vnd.sqlite3")
            :: ( "Content-Disposition",
                 Printf.sprintf "attachment; filename=\"%s\"" (filename ()) )
            :: Http.private_headers)
          (fun stream ->
            Lwt.finalize
              (fun () ->
                Lwt_io.with_file ~mode:Lwt_io.Input path (fun file ->
                    Unix.unlink path;
                    let rec send () =
                      let* chunk = Lwt_io.read ~count:65536 file in
                      if chunk = "" then Lwt.return_unit
                      else
                        let* () =
                          Lwt_unix.with_timeout write_timeout (fun () ->
                              Dream.write stream chunk)
                        in
                        send ()
                    in
                    Lwt.catch send (function
                      | End_of_file | Lwt_unix.Timeout -> Lwt.return_unit
                      | Unix.Unix_error ((Unix.EPIPE | Unix.ECONNRESET), _, _)
                        ->
                          Lwt.return_unit
                      | exn -> Lwt.fail exn)))
              cleanup))
      (fun exn ->
        let* () = cleanup () in
        Lwt.fail exn)
