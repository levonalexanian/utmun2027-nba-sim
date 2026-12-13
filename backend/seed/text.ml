exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt

let read_utf8 path =
  let bytes =
    try In_channel.with_open_bin path In_channel.input_all
    with Sys_error message -> fail "%s" message
  in
  if not (String.is_valid_utf_8 bytes) then fail "%s: invalid UTF-8" path;
  bytes

let lines text =
  String.split_on_char '\n' text
  |> List.map (fun line ->
      if String.ends_with ~suffix:"\r" line then
        String.sub line 0 (String.length line - 1)
      else line)

let trim_end text =
  let rec last index =
    if index >= 0 && String.contains " \t\n\r\011\012" text.[index] then
      last (index - 1)
    else index
  in
  String.sub text 0 (last (String.length text - 1) + 1)

let tsv_rows text =
  match lines (trim_end text) with
  | [] -> []
  | _header :: rows -> List.map (String.split_on_char '\t') rows

let uchars text =
  let decoder = String.get_utf_8_uchar in
  let rec go index acc =
    if index >= String.length text then List.rev acc
    else
      let decoded = decoder text index in
      go
        (index + Uchar.utf_decode_length decoded)
        ((index, Uchar.utf_decode_uchar decoded) :: acc)
  in
  go 0 []

let js_space u =
  match Uchar.to_int u with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 | 0xA0 | 0x1680 | 0x2028 | 0x2029
  | 0x202F | 0x205F | 0x3000 | 0xFEFF ->
      true
  | code -> code >= 0x2000 && code <= 0x200A

let is_letter u =
  match Uucp.Gc.general_category u with
  | `Lu | `Ll | `Lt | `Lm | `Lo -> true
  | _ -> false

let is_mark u =
  match Uucp.Gc.general_category u with `Mn | `Mc | `Me -> true | _ -> false

let has_letter text = List.exists (fun (_, u) -> is_letter u) (uchars text)
let nfkd text = Uunf_string.normalize_utf_8 `NFKD text
let add_uchar buffer u = Buffer.add_utf_8_uchar buffer u

let slugify ~drop text =
  let buffer = Buffer.create (String.length text) in
  let pending_dash = ref false in
  List.iter
    (fun (_, u) ->
      if not (drop u) then
        let code = Uchar.to_int u in
        let ascii =
          if code >= Char.code 'A' && code <= Char.code 'Z' then Some (code + 32)
          else if
            (code >= Char.code 'a' && code <= Char.code 'z')
            || (code >= Char.code '0' && code <= Char.code '9')
          then Some code
          else None
        in
        match ascii with
        | Some code ->
            if !pending_dash && Buffer.length buffer > 0 then
              Buffer.add_char buffer '-';
            pending_dash := false;
            Buffer.add_char buffer (Char.chr code)
        | None -> pending_dash := true)
    (uchars text);
  Buffer.contents buffer

let url_like text =
  let prefix =
    if String.starts_with ~prefix:"https://" text then Some 8
    else if String.starts_with ~prefix:"http://" text then Some 7
    else None
  in
  match prefix with
  | None -> false
  | Some start -> (
      let rest = String.sub text start (String.length text - start) in
      let authority =
        match String.index_from_opt rest 0 '/' with
        | Some stop -> String.sub rest 0 stop
        | None -> rest
      in
      let authority =
        List.fold_left
          (fun part separator ->
            match String.index_opt part separator with
            | Some stop -> String.sub part 0 stop
            | None -> part)
          authority [ '?'; '#' ]
      in
      let host, port =
        match String.rindex_opt authority ':' with
        | Some colon ->
            ( String.sub authority 0 colon,
              Some
                (String.sub authority (colon + 1)
                   (String.length authority - colon - 1)) )
        | None -> (authority, None)
      in
      host <> ""
      && String.for_all
           (fun c -> not (String.contains " \t\n\r<>\\^`{|}\"" c))
           host
      && List.for_all (fun (_, u) -> not (js_space u)) (uchars text)
      &&
      match port with
      | None | Some "" -> true
      | Some port -> String.for_all (fun c -> c >= '0' && c <= '9') port)

let url_spans ~excluded text =
  let chars = Array.of_list (uchars text) in
  let count = Array.length chars in
  let starts_at index prefix =
    let length = String.length prefix in
    let rec go offset =
      offset = length
      || index + offset < count
         && Uchar.to_int (snd chars.(index + offset))
            = Char.code prefix.[offset]
         && go (offset + 1)
    in
    go 0
  in
  let byte_offset index =
    if index >= count then String.length text else fst chars.(index)
  in
  let rec scan index acc =
    if index >= count then List.rev acc
    else
      let prefix =
        if starts_at index "https://" then Some 8
        else if starts_at index "http://" then Some 7
        else None
      in
      match prefix with
      | Some length
        when index + length < count
             && not (excluded (snd chars.(index + length))) ->
          let stop = ref (index + length) in
          while !stop < count && not (excluded (snd chars.(!stop))) do
            incr stop
          done;
          scan !stop ((byte_offset index, byte_offset !stop) :: acc)
      | _ -> scan (index + 1) acc
  in
  scan 0 []

let span_text text (start, stop) = String.sub text start (stop - start)
