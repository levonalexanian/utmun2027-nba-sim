type t = Yojson.Safe.t

let obj fields : t = `Assoc fields
let string v : t = `String v
let int v : t = `Int v
let bool v : t = `Bool v
let float v : t = `Float v
let list v : t = `List v
let null : t = `Null
let strings values = list (List.map string values)
let ints values = list (List.map int values)
let option encode = function Some v -> encode v | None -> null
let to_string = Yojson.Safe.to_string
let parse = Yojson.Safe.from_string
let fields = function `Assoc fields -> fields | _ -> []

let get key value =
  List.assoc_opt key (fields value) |> Option.value ~default:null

let has key value = List.mem_assoc key (fields value)

let as_string = function
  | `String text -> text
  | _ -> invalid_arg "Expected JSON string"

let as_int = function
  | `Int value -> value
  | _ -> invalid_arg "Expected JSON integer"

let as_bool = function
  | `Bool value -> value
  | _ -> invalid_arg "Expected JSON boolean"

let as_list = function
  | `List values -> values
  | _ -> invalid_arg "Expected JSON list"

let extend value additions =
  let fields = fields value in
  let fields =
    List.fold_left
      (fun fields (key, value) ->
        if List.mem_assoc key fields then
          invalid_arg ("Duplicate JSON key " ^ key);
        (key, value) :: fields)
      (List.rev fields) additions
  in
  obj (List.rev fields)

let rec valid_utf8 : t -> bool = function
  | `String value -> String.is_valid_utf_8 value
  | `Assoc fields ->
      List.for_all
        (fun (key, value) -> String.is_valid_utf_8 key && valid_utf8 value)
        fields
  | `List items -> List.for_all valid_utf8 items
  | _ -> true
