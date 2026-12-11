let ( let* ) = Lwt.bind
let ( let+ ) f g = Lwt.map g f

module Pool = Caqti_lwt_unix.System.Pool

type lease = { connection : Caqti_lwt.connection; mutable reusable : bool }
type pool = (lease, Caqti.Error.t) Pool.t

let active_lease = Lwt.new_key ()
let request_pool : pool Dream.field = Dream.new_field ~name:"league_api_pool" ()

let reader_pool : pool Dream.field =
  Dream.new_field ~name:"league_api_reader" ()

let pool ?(write = true) db_path =
  let path =
    if Filename.is_relative db_path then Filename.concat (Sys.getcwd ()) db_path
    else db_path
  in
  let path = Uri.pct_encode ~component:`Path path in
  let uri =
    Uri.make ~scheme:"sqlite3" ~path () |> fun uri ->
    Uri.with_query' uri
      [
        ("busy_timeout", "5000");
        ("create", "false");
        ("write", string_of_bool write);
      ]
  in
  Pool.create
    ~config:(Caqti.Pool.Config.create ~max_size:1 ())
    ~check:(fun lease report -> report lease.reusable)
    ~sw:Caqti_lwt.Switch.eternal ~stdenv:()
    (fun () ->
      Lwt.map
        (Result.map (fun connection -> { connection; reusable = true }))
        (Caqti_lwt_unix.connect uri))
    (fun lease ->
      let module Connection = (val lease.connection) in
      if lease.reusable then Connection.disconnect () else Lwt.return_unit)

let borrow field req work =
  let pool = Option.get (Dream.field req field) in
  let* result =
    Pool.use
      (fun lease ->
        Lwt.with_value active_lease (Some lease) (fun () ->
            let+ value = work lease.connection in
            Ok value))
      pool
  in
  Caqti_lwt.or_fail result

let use req work = borrow request_pool req work
let read req work = borrow reader_pool req work

let discard (module Connection : Caqti_lwt.CONNECTION) operation error =
  Dream.error (fun log ->
      log "%s failed: %s" operation (Printexc.to_string error));
  Option.iter (fun lease -> lease.reusable <- false) (Lwt.get active_lease);
  Lwt.catch Connection.disconnect (fun error ->
      Dream.error (fun log ->
          log "SQLite disconnect failed: %s" (Printexc.to_string error));
      Lwt.return_unit)

type parameter = Int of int | Text of string | Null
type params = Params : 'a Caqti_type.t * 'a -> params

let rec pack = function
  | [] -> Params (Caqti_type.unit, ())
  | parameter :: rest -> (
      let (Params (rest_type, rest)) = pack rest in
      let open Caqti_type in
      match parameter with
      | Int v -> Params (t2 int rest_type, (v, rest))
      | Text v -> Params (t2 string rest_type, (v, rest))
      | Null -> Params (t2 (option string) rest_type, (None, rest)))

let int v = Int v
let text v = Text v
let bool v = Int (Bool.to_int v)
let option encode = function Some v -> encode v | None -> Null

let exec (module Db : Caqti_lwt.CONNECTION) sql args =
  let open Caqti_request.Infix in
  let (Params (types, values)) = pack args in
  let* result =
    Db.exec ((types ->. Caqti_type.unit) ~oneshot:true sql) values
  in
  Caqti_lwt.or_fail result

let query (module Db : Caqti_lwt.CONNECTION) sql args =
  let open Caqti_request.Infix in
  let (Params (types, values)) = pack args in
  let* result =
    Db.collect_list ((types ->* Caqti_type.string) ~oneshot:true sql) values
  in
  let+ rows = Caqti_lwt.or_fail result in
  List.map Json.parse rows

let returning_int (module Db : Caqti_lwt.CONNECTION) sql args =
  let open Caqti_request.Infix in
  let (Params (types, values)) = pack args in
  let* result =
    Db.find_opt ((types ->? Caqti_type.int) ~oneshot:true sql) values
  in
  Caqti_lwt.or_fail result

let object_expr ?(json = []) ?(booleans = []) fields =
  let column key =
    let name = "v.\"" ^ key ^ "\"" in
    if List.mem key json then "json(" ^ name ^ ")"
    else if List.mem key booleans then
      "json(CASE WHEN " ^ name ^ " THEN 'true' ELSE 'false' END)"
    else name
  in
  "json_object("
  ^ String.concat ", "
      (List.map (fun key -> "'" ^ key ^ "', " ^ column key) fields)
  ^ ")"

let rows ?json ?booleans db fields sql args =
  let expr = object_expr ?json ?booleans fields in
  query db ("SELECT " ^ expr ^ " FROM (" ^ sql ^ ") v") args

let single = function
  | [ row ] -> row
  | [] -> Error.not_found "The requested record was not found."
  | _ -> failwith "Expected a single database row"

let one ?json ?booleans db fields sql args =
  let+ result = rows ?json ?booleans db fields sql args in
  single result

let maybe ?json ?booleans db fields sql args =
  let+ result = rows ?json ?booleans db fields sql args in
  match result with [] -> None | _ -> Some (single result)

let scalar db sql args =
  let+ result = query db ("SELECT json_quote(value) FROM (" ^ sql ^ ")") args in
  single result

let scalar_int db sql args =
  let+ result = scalar db sql args in
  Json.as_int result

let id db = scalar_int db "SELECT last_insert_rowid() AS value" []

let timestamp column =
  "CASE WHEN typeof(" ^ column ^ ") IN ('integer', 'real') THEN "
  ^ "strftime('%Y-%m-%dT%H:%M:%fZ', " ^ column ^ " / 1000.0, 'unixepoch') "
  ^ "ELSE strftime('%Y-%m-%dT%H:%M:%fZ', " ^ column ^ ") END"

let now = "CAST((julianday('now') - 2440587.5) * 86400000.0 AS INTEGER)"

let transaction ?(write = false) db work =
  let* () = exec db (if write then "BEGIN IMMEDIATE" else "BEGIN") [] in
  Lwt.catch
    (fun () ->
      let* value = work db in
      let+ () = exec db "COMMIT" [] in
      value)
    (fun error ->
      let* () =
        Lwt.catch
          (fun () -> exec db "ROLLBACK" [])
          (discard db "SQLite rollback")
      in
      Lwt.fail error)

let placeholders values = String.concat "," (List.map (fun _ -> "?") values)
