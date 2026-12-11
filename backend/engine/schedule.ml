open Domain

let round_robin participants =
  let ring = Array.of_list participants in
  let n = Array.length ring in
  List.init (n - 1) (fun _ ->
      let pairs = List.init (n / 2) (fun i -> (ring.(i), ring.(n - 1 - i))) in
      let last = ring.(n - 1) in
      for i = n - 1 downto 2 do
        ring.(i) <- ring.(i - 1)
      done;
      ring.(1) <- last;
      pairs)

let division_rounds division =
  let padded =
    if List.length division = 5 then None :: List.map Option.some division
    else List.map Option.some division
  in
  round_robin padded
  |> List.map (fun round ->
      List.fold_left
        (fun (games, bye) -> function
          | Some home, Some away -> ((home, away) :: games, bye)
          | Some team, None | None, Some team -> (games, Some team)
          | None, None -> (games, bye))
        ([], None) round)

let divisions teams =
  List.fold_right
    (fun team groups ->
      match groups with
      | (first :: _ as group) :: rest when team.division = first.division ->
          (team :: group) :: rest
      | _ -> [ team ] :: groups)
    (List.sort (fun a b -> String.compare a.division b.division) teams)
    []

let extra_rounds rng teams groups =
  match
    List.sort (fun a b -> Int.compare (List.length a) (List.length b)) groups
  with
  | [ small_a; small_b; large ] ->
      let rounds group = division_rounds (Random_stream.shuffle rng group) in
      let rounds_a = rounds small_a in
      let rounds_b = rounds small_b in
      let large = rounds large in
      let small =
        List.map2
          (fun (games_a, bye_a) (games_b, bye_b) ->
            ((Option.get bye_a, Option.get bye_b) :: games_a) @ games_b)
          rounds_a rounds_b
      in
      round_robin (Random_stream.shuffle rng teams)
      @ List.map2 (fun a (b, _) -> a @ b) small large
  | _ -> assert false

let balance_venues first second =
  let opponents games =
    let table = Hashtbl.create 32 in
    List.iter
      (fun (a, b) ->
        Hashtbl.add table a.id b;
        Hashtbl.add table b.id a)
      games;
    table
  in
  let first_opponents = opponents first
  and second_opponents = opponents second in
  let visited = Hashtbl.create 32 in
  let rec orient team (first, second) =
    if Hashtbl.mem visited team.id then (first, second)
    else
      let middle = Hashtbl.find first_opponents team.id in
      let next = Hashtbl.find second_opponents middle.id in
      Hashtbl.add visited team.id ();
      Hashtbl.add visited middle.id ();
      orient next ((team, middle) :: first, (middle, next) :: second)
  in
  List.fold_left (fun rounds (team, _) -> orient team rounds) ([], []) first

let rec balance_rounds = function
  | first :: second :: rest ->
      let first, second = balance_venues first second in
      first :: second :: balance_rounds rest
  | [] -> []
  | _ -> assert false

let schedule ~start_year ~season_seed teams =
  let teams = List.sort (fun a b -> String.compare a.abbr b.abbr) teams in
  let east, west =
    List.partition (fun (team : team) -> team.conference = East) teams
  in
  let east_divisions = divisions east and west_divisions = divisions west in
  let valid groups =
    List.sort compare (List.map List.length groups) = [ 5; 5; 6 ]
  in
  if
    not
      (unique (List.map (fun team -> team.id) teams)
      && unique (List.map (fun team -> String.uppercase_ascii team.abbr) teams)
      && valid east_divisions && valid west_divisions)
  then
    Error
      "The league must have unique teams and divisions of 5, 5 and 6 in each \
       conference"
  else
    let rng =
      Random_stream.create
        (Random_stream.derive ~start_year ~season_seed Schedule)
    in
    let one_round = round_robin (Random_stream.shuffle rng teams) in
    let reversed =
      List.map (List.map (fun (home, away) -> (away, home))) one_round
    in
    let east_extra = extra_rounds rng east east_divisions in
    let west_extra = extra_rounds rng west west_divisions in
    let extras =
      List.map2 ( @ ) east_extra west_extra
      |> balance_rounds |> Random_stream.shuffle rng
    in
    let first_extra = List.take 10 extras
    and second_extra = List.drop 10 extras in
    let first = Random_stream.shuffle rng (one_round @ first_extra) in
    let second = Random_stream.shuffle rng (reversed @ second_extra) in
    let games =
      List.mapi
        (fun index round ->
          Random_stream.shuffle rng round
          |> List.mapi (fun slot (home, away) ->
              let day = (2 * index) + (slot / 8) + 1 in
              let seed =
                Random_stream.derive ~start_year ~season_seed
                  (Regular_game { day; home = home.abbr; away = away.abbr })
              in
              { day; home; away; seed }))
        (first @ second)
      |> List.concat
      |> List.sort (fun (a : scheduled_game) b ->
          compare
            (a.day, a.home.abbr, a.away.abbr)
            (b.day, b.home.abbr, b.away.abbr))
    in
    Ok games

let leap year = year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)

let month_length year = function
  | 2 -> if leap year then 29 else 28
  | 4 | 6 | 9 | 11 -> 30
  | _ -> 31

let ordinal year month day =
  let prior = year - 1 in
  let elapsed = (365 * prior) + (prior / 4) - (prior / 100) + (prior / 400) in
  let months =
    List.init (month - 1) (fun index -> month_length year (index + 1))
  in
  elapsed + List.fold_left ( + ) day months

let day_of_date ~start_year date =
  match String.split_on_char '-' date with
  | [ year; month; day ] -> (
      match
        (int_of_string_opt year, int_of_string_opt month, int_of_string_opt day)
      with
      | Some year, Some month, Some day
        when start_year >= 1 && start_year <= 9999 && year >= start_year
             && year <= 9999 && month >= 1 && month <= 12 && day >= 1
             && day <= month_length year month
             && date = Printf.sprintf "%04d-%02d-%02d" year month day ->
          let elapsed = ordinal year month day - ordinal start_year 10 20 + 1 in
          if elapsed >= 1 then Some elapsed else None
      | _ -> None)
  | _ -> None

let date_of_day ~start_year day =
  let rec convert year month offset =
    let length = month_length year month in
    if offset <= length then
      Some (Printf.sprintf "%04d-%02d-%02d" year month offset)
    else if month < 12 then convert year (month + 1) (offset - length)
    else convert (year + 1) 1 (offset - length)
  in
  if
    start_year < 1 || start_year > 9999 || day < 1
    || day > ordinal 9999 12 31 - ordinal start_year 10 20 + 1
  then None
  else convert start_year 10 (day + 19)
