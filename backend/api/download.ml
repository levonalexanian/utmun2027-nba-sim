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
    let current = Mtime_clock.elapsed () |> Mtime.Span.to_float_ns in
    let nanoseconds = 1e9 in
    if !active then Http.rate_limited retry_delay;
    if current < !next_at then
      Http.rate_limited
        (int_of_float (ceil ((!next_at -. current) /. nanoseconds)));
    active := true;
    next_at := current +. (float_of_int retry_delay *. nanoseconds);
    let owned = ref None in
    let cleanup () =
      active := false;
      Option.iter Office.remove_private_file !owned;
      Lwt.return_unit
    in
    Lwt.catch
      (fun () ->
        let* path =
          Lwt.no_cancel
            (Lwt_preemptive.detach
               (fun () ->
                 Office.create_private_copy
                   ~next_path:(fun () ->
                     Filename.concat
                       (Filename.get_temp_dir_name ())
                       ("nba-sim-" ^ Office.checkpoint_key ()))
                   (fun path ->
                     Office.vacuum office.Office.db_path path;
                     path))
               ())
        in
        owned := Some path;
        let* file = Lwt_io.open_file ~mode:Lwt_io.Input path in
        let close () = Lwt.finalize (fun () -> Lwt_io.close file) cleanup in
        Lwt.catch
          (fun () ->
            let* length = Lwt_io.length file in
            Office.remove_private_file path;
            owned := None;
            Dream.stream
              ~headers:
                (("Content-Type", "application/vnd.sqlite3")
                :: ("Content-Length", Int64.to_string length)
                :: ("Connection", "close")
                :: ( "Content-Disposition",
                     Printf.sprintf "attachment; filename=\"%s\"" (filename ())
                   )
                :: Http.private_headers)
              (fun stream ->
                Lwt.finalize
                  (fun () ->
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
                    Lwt.catch send (fun exn ->
                        Dream.abort_stream stream exn;
                        Lwt.return_unit))
                  close))
          (fun exn ->
            let* () = Lwt_io.close file in
            Lwt.fail exn))
      (fun exn ->
        let* () = cleanup () in
        Lwt.fail exn)
