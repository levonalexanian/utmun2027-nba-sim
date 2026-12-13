type t = Null | Int of int | Float of float | Text of string
type row = (string * t) list

let equal a b =
  match (a, b) with
  | Null, Null -> true
  | Text a, Text b -> String.equal a b
  | Int a, Int b -> a = b
  | Int a, Float b | Float b, Int a -> Float.of_int a = b
  | Float a, Float b -> a = b
  | _ -> false

let field row key = List.assoc_opt key row |> Option.value ~default:Null
let set row key value = List.remove_assoc key row @ [ (key, value) ]

let same_facts actual expected =
  List.for_all
    (fun (key, value) ->
      match List.assoc_opt key actual with
      | Some found -> equal found value
      | None -> false)
    expected

let int row key =
  match field row key with
  | Int value -> value
  | Float value when Float.is_integer value -> Float.to_int value
  | _ -> invalid_arg ("Expected an integer " ^ key)

let int_opt row key =
  match field row key with
  | Int value -> Some value
  | Float value when Float.is_integer value -> Some (Float.to_int value)
  | _ -> None

let float row key =
  match field row key with
  | Int value -> Float.of_int value
  | Float value -> value
  | _ -> invalid_arg ("Expected a number " ^ key)

let text row key = match field row key with Text value -> value | _ -> ""

let text_opt row key =
  match field row key with Text value -> Some value | _ -> None

let truthy = function
  | Null -> false
  | Int value -> value <> 0
  | Float value -> value <> 0. && not (Float.is_nan value)
  | Text value -> value <> ""

let to_string = function
  | Null -> "null"
  | Int value -> string_of_int value
  | Float value -> Printf.sprintf "%.17g" value
  | Text value -> value
