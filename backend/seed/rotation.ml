exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt

let aliases =
  [
    ("xavier-tillman-sr", "xavier-tillman");
    ("ron-holland", "ronald-holland-ii");
    ("cameron-christie", "cam-christie");
    ("herb-jones", "herbert-jones");
    ("moe-wagner", "moritz-wagner");
  ]

let minutes_aliases = [ ("bobby-portis", "bobby-portis-jr") ]

let no_appearances =
  [
    "kyrie-irving";
    "fred-vanvleet";
    "tyrese-haliburton";
    "damian-lillard";
    "thomas-sorber";
  ]

let translations =
  [
    (0x0111, "d");
    (0x00F8, "o");
    (0x0142, "l");
    (0x00DF, "ss");
    (0x0131, "i");
    (0x00E6, "ae");
    (0x0153, "oe");
    (Char.code '.', "");
    (Char.code '\'', "");
    (0x2019, "");
  ]

let lower text =
  let buffer = Buffer.create (String.length text) in
  List.iter
    (fun (_, u) ->
      match Uucp.Case.Map.to_lower u with
      | `Self -> Buffer.add_utf_8_uchar buffer u
      | `Uchars us -> List.iter (Buffer.add_utf_8_uchar buffer) us)
    (Text.uchars text);
  Buffer.contents buffer

let slug name =
  let decomposed = Text.nfkd (lower name) in
  let buffer = Buffer.create (String.length decomposed) in
  List.iter
    (fun (_, u) ->
      match List.assoc_opt (Uchar.to_int u) translations with
      | Some replacement -> Buffer.add_string buffer replacement
      | None -> Buffer.add_utf_8_uchar buffer u)
    (Text.uchars decomposed);
  Text.slugify ~drop:Text.is_mark (Buffer.contents buffer)

let parse_csv text =
  let length = String.length text in
  let rows = ref [] and row = ref [] and field = Buffer.create 64 in
  let finish_field () =
    row := Buffer.contents field :: !row;
    Buffer.clear field
  in
  let finish_row () =
    finish_field ();
    rows := List.rev !row :: !rows;
    row := []
  in
  let rec plain index =
    if index >= length then (
      if Buffer.length field > 0 || !row <> [] then finish_row ())
    else
      match text.[index] with
      | ',' ->
          finish_field ();
          plain (index + 1)
      | '\n' ->
          finish_row ();
          plain (index + 1)
      | '\r' when index + 1 < length && text.[index + 1] = '\n' ->
          finish_row ();
          plain (index + 2)
      | '"' when Buffer.length field = 0 -> quoted (index + 1)
      | c ->
          Buffer.add_char field c;
          plain (index + 1)
  and quoted index =
    if index >= length then fail "Unterminated quoted CSV field"
    else if text.[index] = '"' then
      if index + 1 < length && text.[index + 1] = '"' then (
        Buffer.add_char field '"';
        quoted (index + 2))
      else plain (index + 1)
    else (
      Buffer.add_char field text.[index];
      quoted (index + 1))
  in
  plain 0;
  match List.rev !rows with
  | [] -> []
  | header :: rows ->
      List.map
        (fun row ->
          List.mapi
            (fun index key ->
              (key, Option.value (List.nth_opt row index) ~default:""))
            header)
        rows

let read_source directory file =
  parse_csv (Text.read_utf8 (Filename.concat directory file))

let count table key = Option.value (Hashtbl.find_opt table key) ~default:0
let bump table key amount = Hashtbl.replace table key (count table key + amount)

let rotation manifest directory =
  let minutes = Hashtbl.create 1024 in
  List.iter
    (fun row ->
      Hashtbl.replace minutes
        (slug (List.assoc "player" row))
        (int_of_string (List.assoc "mp" row)))
    (read_source directory "per100.csv");
  let starts = Hashtbl.create 1024 and appearances = Hashtbl.create 1024 in
  List.iter
    (fun row ->
      let get key = Option.value (List.assoc_opt key row) ~default:"" in
      if
        get "season_type" = "Regular Season"
        && get "did_not_play" = "false"
        && get "game_id" <> "401809839"
      then begin
        let player = slug (get "player") in
        bump appearances player 1;
        bump starts player (if get "starter" = "true" then 1 else 0)
      end)
    (read_source directory "box_scores.csv");
  let teams = Hashtbl.create 32 in
  (match Text.lines manifest with
  | [] -> ()
  | _ :: rows ->
      List.iter
        (fun line ->
          match String.split_on_char '\t' line with
          | team :: player :: _ ->
              let key =
                Option.value (List.assoc_opt player aliases) ~default:player
              in
              let minutes_key =
                Option.value (List.assoc_opt key minutes_aliases) ~default:key
              in
              if
                ((not (Hashtbl.mem minutes minutes_key))
                || not (Hashtbl.mem appearances key))
                && not (List.mem player no_appearances)
              then fail "No matching rotation data for %s %s" team player;
              let started = count starts key in
              let regular_starter =
                started >= 10 && 2 * started >= count appearances key
              in
              let entry =
                ( (if regular_starter then -1 else 0),
                  -count minutes minutes_key,
                  -started,
                  player )
              in
              Hashtbl.replace teams team
                (entry :: Option.value (Hashtbl.find_opt teams team) ~default:[])
          | _ -> ())
        (List.filter (( <> ) "") rows));
  let buffer = Buffer.create 16384 in
  Buffer.add_string buffer "team\tslug\trotationOrder\n";
  Hashtbl.fold (fun team players acc -> (team, players) :: acc) teams []
  |> List.sort compare
  |> List.iter (fun (team, players) ->
      List.sort compare players
      |> List.iteri (fun index (_, _, _, player) ->
          Buffer.add_string buffer
            (Printf.sprintf "%s\t%s\t%d\n" team player (index + 1))));
  Buffer.contents buffer
