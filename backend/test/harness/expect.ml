exception Failed of string

let fail fmt = Printf.ksprintf (fun message -> raise (Failed message)) fmt

let check condition fmt =
  Printf.ksprintf
    (fun message -> if not condition then raise (Failed message))
    fmt

let regexp ?(caseless = false) ?(multiline = false) pattern =
  Re.Perl.compile_pat
    ~opts:
      ((if caseless then [ `Caseless ] else [])
      @ if multiline then [ `Multiline ] else [])
    pattern

let matches regexp text = Re.execp regexp text

let matching ?(what = "text") regexp text =
  if not (matches regexp text) then
    fail "Expected %s to match the pattern, got:\n%s" what text

let not_matching ?(what = "text") regexp text =
  if matches regexp text then
    fail "Expected %s not to match the pattern, got:\n%s" what text

let int ?(what = "value") expected actual =
  if expected <> actual then fail "Expected %s %d, got %d" what expected actual

let string ?(what = "value") expected actual =
  if expected <> actual then fail "Expected %s %S, got %S" what expected actual

let string_opt ?(what = "value") expected actual =
  let show = function
    | Some value -> Printf.sprintf "%S" value
    | None -> "nothing"
  in
  if expected <> actual then
    fail "Expected %s %s, got %s" what (show expected) (show actual)

let strings ?(what = "values") expected actual =
  if expected <> actual then
    fail "Expected %s [%s], got [%s]" what
      (String.concat "; " expected)
      (String.concat "; " actual)
