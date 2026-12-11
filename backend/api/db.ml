let ( let* ) = Lwt.bind
let ( let+ ) f g = Lwt.map g f

type t = (module Caqti_lwt.CONNECTION)
type parameter = Int of int | Int64 of int64 | Text of string | Null
type params = Params : 'a Caqti_type.t * 'a -> params

let rec pack = function
  | [] -> Params (Caqti_type.unit, ())
  | parameter :: rest -> (
      let (Params (rest_type, rest)) = pack rest in
      let open Caqti_type in
      match parameter with
      | Int v -> Params (t2 int rest_type, (v, rest))
      | Int64 v -> Params (t2 int64 rest_type, (v, rest))
      | Text v -> Params (t2 string rest_type, (v, rest))
      | Null -> Params (t2 (option string) rest_type, (None, rest)))

let int v = Int v
let int64 v = Int64 v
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

let count db sql args =
  let+ result = scalar db sql args in
  Json.as_int result

let id db = count db "SELECT last_insert_rowid() AS value" []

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
        Lwt.catch (fun () -> exec db "ROLLBACK" []) (fun _ -> Lwt.return_unit)
      in
      Lwt.fail error)

let placeholders values = String.concat "," (List.map (fun _ -> "?") values)
