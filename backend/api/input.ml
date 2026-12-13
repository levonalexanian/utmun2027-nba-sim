let token name value =
  if
    String.length value = 0
    || String.length value > 80
    || not
         (String.for_all
            (function
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' -> true
              | _ -> false)
            value)
  then Error.invalid ~field:name (name ^ " has an invalid format.");
  value

let trim value =
  let first = ref (String.length value) and last = ref 0 in
  Uutf.String.fold_utf_8
    (fun () index -> function
      | `Uchar ch when Uucp.White.is_white_space ch -> ()
      | `Uchar ch ->
          first := min !first index;
          last := index + Uchar.utf_8_byte_length ch
      | `Malformed _ -> Error.invalid "Expected UTF-8 text.")
    () value;
  if !last = 0 then "" else String.sub value !first (!last - !first)

let text ?(max = 1000) name value =
  let value = trim value in
  if String.contains value '\000' then
    Error.invalid ~field:name (name ^ " cannot contain NUL.");
  if value = "" || String.length value > max then
    Error.invalid ~field:name
      (Printf.sprintf "%s must be between 1 and %d bytes." name max);
  value

let team ?(name = "team") value =
  let length = String.length value in
  if
    length < 2 || length > 3
    || not (String.for_all (function 'A' .. 'Z' -> true | _ -> false) value)
  then Error.invalid ~field:name "A team must be an uppercase abbreviation.";
  value

let integer ?(min = 1) ?(max = 9007199254740991) name value =
  if value < min || value > max then
    Error.invalid ~field:name
      (Printf.sprintf "%s must be between %d and %d." name min max);
  value

let parse_int ?min ?max name value =
  if
    value = ""
    || not (String.for_all (function '0' .. '9' -> true | _ -> false) value)
  then Error.invalid ~field:name (name ^ " must be an integer.");
  match int_of_string_opt value with
  | None -> Error.invalid ~field:name (name ^ " must be an integer.")
  | Some value -> integer ?min ?max name value

let choice name values value =
  if not (List.mem value values) then
    Error.invalid ~field:name (name ^ " has an invalid value.");
  value

let parameters : (string * string) list Dream.field =
  Dream.new_field ~name:"query" ()

let queries req = Option.get (Dream.field req parameters)
let query req name parse = List.assoc_opt name (queries req) |> Option.map parse

let parse_year name =
  parse_int ~min:Engine.Draft_rules.opening_year ~max:9999 name

let year req = query req "season" (parse_year "season")

let draft_year req =
  match (year req, query req "year" (parse_year "year")) with
  | None, y | y, None -> y
  | _ -> Error.invalid ~field:"season" "Supply only one draft season."

let query_team req = query req "team" (team ~name:"team")
let param_team req = Dream.param req "team" |> team
let param_slug req = Dream.param req "slug" |> token "slug"
let param_id req = Dream.param req "id" |> parse_int "id"

let page req =
  ( query req "limit" (parse_int ~max:100 "limit") |> Option.value ~default:50,
    query req "offset" (parse_int ~min:0 "offset") |> Option.value ~default:0 )

let fail_type name expected =
  Error.invalid ~field:name (name ^ " must be " ^ expected ^ ".")

let a_string name = function `String v -> v | _ -> fail_type name "a string"
let an_int name = function `Int v -> v | _ -> fail_type name "an integer"
let a_bool name = function `Bool v -> v | _ -> fail_type name "a boolean"

let an_object name = function
  | `Assoc fields -> fields
  | _ -> fail_type name "an object"

let an_array ?(max = 100) decode name = function
  | `List values when List.length values <= max ->
      List.mapi
        (fun index value -> decode (Printf.sprintf "%s[%d]" name index) value)
        values
  | `List _ ->
      Error.invalid ~field:name
        (Printf.sprintf "%s can contain at most %d entries." name max)
  | _ -> fail_type name "an array"

let field_path parent key =
  if parent = "" || parent = "body" then key else parent ^ "." ^ key

let require ?(at = "") name decode obj =
  let path = field_path at name in
  if not (Json.has name obj) then
    Error.invalid ~field:path (path ^ " is required.");
  decode path (Json.get name obj)

let optional ?(at = "") name decode obj =
  match Json.get name obj with
  | `Null -> None
  | value -> Some (decode (field_path at name) value)

type 'a patch = Absent | Null | Value of 'a

let patch name decode obj =
  match Json.get name obj with
  | `Null when not (Json.has name obj) -> Absent
  | `Null -> Null
  | value -> Value (decode name value)

let patch_value name decode obj default =
  match patch name decode obj with
  | Absent -> default
  | Null -> Error.invalid ~field:name (name ^ " must not be null.")
  | Value value -> value

let string_field ?max name value = a_string name value |> text ?max name
let int_field ?min ?max name value = an_int name value |> integer ?min ?max name
let positive_int_field name value = int_field name value
let team_field name value = a_string name value |> team ~name
let slug_field name value = a_string name value |> token name
let enum_field values name value = a_string name value |> choice name values
let note name value = string_field name value
let actor body = optional "actorNote" (string_field ~max:300) body

let object_ ?(allow_actor = false) allowed name value =
  let fields = an_object name value in
  let allowed = if allow_actor then "actorNote" :: allowed else allowed in
  let seen = Hashtbl.create (List.length allowed) in
  List.iter
    (fun (key, _) ->
      let field = field_path name key in
      if not (List.mem key allowed) then
        Error.invalid ~field ("Unknown field " ^ key ^ ".");
      if Hashtbl.mem seen key then
        Error.invalid ~field ("Duplicate field " ^ key ^ ".");
      Hashtbl.add seen key ())
    fields;
  if allow_actor then ignore (actor value);
  value

let confirmation value body =
  if require "confirmation" a_string body <> value then
    Error.invalid ~field:"confirmation" ("Type " ^ value ^ " to confirm.")

let unique name values =
  if List.length values <> List.length (List.sort_uniq compare values) then
    Error.invalid ~field:name (name ^ " must contain distinct entries.");
  values
