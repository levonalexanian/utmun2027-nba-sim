type t = string

let generate () =
  let bytes =
    In_channel.with_open_bin "/dev/urandom" (fun input ->
        really_input_string input 16)
  in
  let hex = Buffer.create 32 in
  String.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex ^ ".db"

let valid key =
  String.length key = 35
  && String.ends_with ~suffix:".db" key
  && String.for_all
       (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false)
       (String.sub key 0 32)

let of_string key = if valid key then Some key else None
let to_string key = key
