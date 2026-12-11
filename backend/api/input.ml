let token ?(max = 80) name value =
  if
    String.length value = 0
    || String.length value > max
    || not
         (String.for_all
            (function
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' -> true
              | _ -> false)
            value)
  then Error.invalid ~field:name (name ^ " has an invalid format.");
  value

let text ?(max = 1000) name value =
  let value = String.trim value in
  if value = "" || String.length value > max || String.contains value '\000'
  then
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

let slug value = token "player slug" value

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

let query req name parse =
  match Dream.queries req name with
  | [] -> None
  | [ value ] -> Some (parse value)
  | _ -> Error.invalid ~field:name (name ^ " must occur once.")

let year req = query req "season" (parse_int ~min:2026 ~max:9999 "season")
let query_team req = query req "team" (team ~name:"team")
let param_team req = Dream.param req "team" |> team
let param_slug req = Dream.param req "slug" |> slug
let param_id req = Dream.param req "id" |> parse_int "id"
let default v = Option.value ~default:v

let page req =
  ( query req "limit" (parse_int ~max:100 "limit") |> default 50,
    query req "offset" (parse_int ~min:0 ~max:100000 "offset") |> default 0 )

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
        (fun index value ->
          let path = Printf.sprintf "%s[%d]" name index in
          try decode path value
          with Error.Api error when error.status = `Bad_Request ->
            let field =
              match Json.get "field" error.details with
              | `String field when field <> path -> path ^ "." ^ field
              | _ -> path
            in
            Error.invalid ~field error.message)
        values
  | `List _ -> Error.invalid ~field:name (name ^ " has too many entries.")
  | _ -> fail_type name "an array"

let object_ ?(allow_actor = false) allowed name value =
  let fields = an_object name value in
  let allowed = if allow_actor then "actorNote" :: allowed else allowed in
  let names = List.map fst fields in
  if List.length names <> List.length (List.sort_uniq String.compare names) then
    Error.invalid ~field:name (name ^ " has duplicate fields.");
  List.iter
    (fun key ->
      if not (List.mem key allowed) then
        Error.invalid ~field:key ("Unknown field " ^ key ^ "."))
    names;
  value

let require name decode obj =
  if not (Json.has name obj) then
    Error.invalid ~field:name (name ^ " is required.");
  decode name (Json.get name obj)

let optional name decode obj =
  match Json.get name obj with
  | `Null -> None
  | value -> Some (decode name value)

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
let team_field name value = a_string name value |> team ~name
let slug_field name value = a_string name value |> token name
let enum_field values name value = a_string name value |> choice name values
let note = string_field
let actor body = optional "actorNote" (note ~max:300) body

let confirmation value body =
  if require "confirmation" a_string body <> value then
    Error.invalid ~field:"confirmation" ("Type " ^ value ^ " to confirm.")

let unique name values =
  if List.length values <> List.length (List.sort_uniq compare values) then
    Error.invalid ~field:name (name ^ " must contain distinct entries.");
  values
