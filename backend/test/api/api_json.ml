open Harness

type t = Yojson.Safe.t

let show value =
  let text = Yojson.Safe.to_string value in
  if String.length text <= 2000 then text else String.sub text 0 2000 ^ "..."

let o fields : t = `Assoc fields
let s value : t = `String value
let i value : t = `Int value
let b value : t = `Bool value
let l values : t = `List values
let null : t = `Null
let empty = o []
let ints values = l (List.map i values)
let strs values = l (List.map s values)
let opt_int = function Some value -> i value | None -> null

let ( $? ) value key =
  match value with
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> Expect.fail "Expected an object with %S, got %s" key (show value)

let ( $ ) value key =
  match value $? key with
  | Some field -> field
  | None -> Expect.fail "Expected field %S in %s" key (show value)

let has key value = Option.is_some (value $? key)

let set fields value =
  match value with
  | `Assoc existing ->
      let replaced =
        List.map
          (fun (key, old) ->
            (key, Option.value (List.assoc_opt key fields) ~default:old))
          existing
      in
      `Assoc
        (replaced
        @ List.filter (fun (key, _) -> not (List.mem_assoc key existing)) fields
        )
  | _ -> Expect.fail "Expected an object to extend, got %s" (show value)

let without key = function
  | `Assoc fields -> `Assoc (List.remove_assoc key fields)
  | value -> Expect.fail "Expected an object, got %s" (show value)

let list = function
  | `List values -> values
  | value -> Expect.fail "Expected an array, got %s" (show value)

let int = function
  | `Int value -> value
  | `Float value when Float.is_integer value -> Float.to_int value
  | value -> Expect.fail "Expected an integer, got %s" (show value)

let float = function
  | `Int value -> Float.of_int value
  | `Float value -> value
  | value -> Expect.fail "Expected a number, got %s" (show value)

let str = function
  | `String value -> value
  | value -> Expect.fail "Expected a string, got %s" (show value)

let bool = function
  | `Bool value -> value
  | value -> Expect.fail "Expected a boolean, got %s" (show value)

let is_null = function `Null -> true | _ -> false

let truthy = function
  | `Null | `Bool false | `String "" -> false
  | `Int 0 -> false
  | `Float value -> value <> 0. && not (Float.is_nan value)
  | _ -> true

let rec equal (a : t) (b : t) =
  match (a, b) with
  | `Int x, `Float y | `Float y, `Int x -> Float.of_int x = y
  | `Intlit x, `Intlit y -> String.equal x y
  | `List xs, `List ys ->
      List.length xs = List.length ys && List.for_all2 equal xs ys
  | `Assoc xs, `Assoc ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (key, x) ->
             match List.assoc_opt key ys with
             | Some y -> equal x y
             | None -> false)
           xs
  | _ -> a = b

let nth values index =
  let values = list values in
  let length = List.length values in
  let index = if index < 0 then length + index else index in
  match List.nth_opt values index with
  | Some value -> value
  | None -> Expect.fail "Expected an element at %d of %d" index length

let first values = nth values 0
let last values = nth values (-1)
let length values = List.length (list values)
let map f values = List.map f (list values)
let filter f values = List.filter f (list values)
let exists f values = List.exists f (list values)
let for_all f values = List.for_all f (list values)
let find_opt f values = List.find_opt f (list values)

let find ?(what = "element") f values =
  match find_opt f values with
  | Some value -> value
  | None -> Expect.fail "Expected a matching %s in %s" what (show values)

let by key value row = equal (row $ key) value
let slug value = str (value $ "slug")
let id value = int (value $ "id")

let rec take count = function
  | [] -> []
  | _ when count <= 0 -> []
  | head :: rest -> head :: take (count - 1) rest

let rec drop count = function
  | [] -> []
  | values when count <= 0 -> values
  | _ :: rest -> drop (count - 1) rest

let slice start stop values = take (stop - start) (drop start values)

let replace index value values =
  List.mapi (fun j old -> if j = index then value else old) values

let distinct values = List.length (List.sort_uniq compare values)
let contains text fragment = Expect.matches (Re.compile (Re.str fragment)) text

let same ?(what = "value") expected actual =
  if not (equal expected actual) then
    Expect.fail "Expected %s %s, got %s" what (show expected) (show actual)

let differ ?(what = "value") unexpected actual =
  if equal unexpected actual then
    Expect.fail "Expected %s to differ from %s" what (show unexpected)

let ok what condition = if not condition then Expect.fail "Expected %s" what
let int_is ?what expected actual = same ?what (i expected) actual
let str_is ?what expected actual = same ?what (s expected) actual
