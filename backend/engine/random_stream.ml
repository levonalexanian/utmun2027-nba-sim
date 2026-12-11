type t = { mutable state : int64 }

type key =
  | Schedule
  | Lottery
  | Regular_game of { day : int; home : string; away : string }
  | Play_in_game of string
  | Playoff_game of { slot : string; number : int }

let derive ~start_year ~season_seed key =
  let year_and_seed =
    [ string_of_int start_year; Int64.to_string season_seed ]
  in
  let components =
    match key with
    | Schedule -> "schedule" :: year_and_seed
    | Lottery -> "lottery" :: year_and_seed
    | Regular_game { day; home; away } ->
        ("game" :: year_and_seed)
        @ [
            "regular";
            string_of_int day;
            String.uppercase_ascii home;
            String.uppercase_ascii away;
          ]
    | Play_in_game slot -> ("game" :: year_and_seed) @ [ "play-in"; slot ]
    | Playoff_game { slot; number } ->
        ("game" :: year_and_seed) @ [ "playoffs"; slot; string_of_int number ]
  in
  let bytes =
    String.concat "|" ("nba-mun/v1" :: components)
    |> Digestif.SHA256.digest_string |> Digestif.SHA256.to_raw_string
  in
  let value = ref 0L in
  for index = 0 to 6 do
    value :=
      Int64.logor
        (Int64.shift_left !value 8)
        (Int64.of_int (Char.code bytes.[index]))
  done;
  Int64.logand !value 0x1f_ffff_ffff_ffffL

let create state = { state }

let next rng =
  let open Int64 in
  rng.state <- add rng.state 0x9e3779b97f4a7c15L;
  let mix state shift factor =
    mul (logxor state (shift_right_logical state shift)) factor
  in
  let bits =
    mix (mix rng.state 30 0xbf58476d1ce4e5b9L) 27 0x94d049bb133111ebL
  in
  logxor bits (shift_right_logical bits 31)

let unit_float rng =
  Int64.to_float (Int64.shift_right_logical (next rng) 11) /. 9007199254740992.

let below rng bound =
  let bound = Int64.of_int bound in
  let space = 9007199254740992L in
  let limit = Int64.sub space (Int64.rem space bound) in
  let rec sample () =
    let value = Int64.shift_right_logical (next rng) 11 in
    if value < limit then Int64.to_int (Int64.rem value bound) else sample ()
  in
  sample ()

let shuffle rng items =
  let items = Array.of_list items in
  for index = Array.length items - 1 downto 1 do
    let target = below rng (index + 1) in
    let value = items.(target) in
    items.(target) <- items.(index);
    items.(index) <- value
  done;
  Array.to_list items
