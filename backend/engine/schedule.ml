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

let team_count = Domain.team_count
let games_per_team = 82
let game_count = team_count * games_per_team / 2
let games_per_day = 8

let valid_venues (team : team) (opponent : team) ~home ~away =
  let total = home + away in
  if team.id = opponent.id then total = 0
  else if team.conference <> opponent.conference then home = 1 && away = 1
  else
    home >= 1 && away >= 1
    && (total = 4 || (total = 3 && team.division <> opponent.division))

let rounds_with_byes division =
  round_robin (None :: List.map Option.some division)
  |> List.map (function
    | (None, Some bye) :: games ->
        ( List.rev_map
            (function
              | Some home, Some away -> (home, away) | _ -> assert false)
            games,
          bye )
    | _ -> assert false)

let divisions teams =
  List.fold_right
    (fun team groups ->
      match groups with
      | (first :: _ as group) :: rest when team.division = first.division ->
          (team :: group) :: rest
      | _ -> [ team ] :: groups)
    (List.sort (fun a b -> String.compare a.division b.division) teams)
    []

type divisions = {
  first_five : team list;
  second_five : team list;
  six : team list;
}

let conference_divisions teams =
  match
    List.stable_sort
      (fun a b -> Int.compare (List.length a) (List.length b))
      (divisions teams)
  with
  | [
   ([ _; _; _; _; _ ] as first_five);
   ([ _; _; _; _; _ ] as second_five);
   ([ _; _; _; _; _; _ ] as six);
  ] ->
      Some { first_five; second_five; six }
  | _ -> None

let conference_rounds rng groups =
  let shuffle teams = Array.of_list (Random_stream.shuffle rng teams) in
  let a = shuffle groups.first_five in
  let b = shuffle groups.second_five in
  let c = shuffle groups.six in
  let repeated =
    List.map2
      (fun (games_a, bye_a) (games_b, bye_b) ->
        ((bye_a, bye_b) :: games_a) @ games_b)
      (rounds_with_byes (Array.to_list a))
      (rounds_with_byes (Array.to_list b))
    |> List.map2 ( @ ) (round_robin (Array.to_list c))
  in
  (* The five bye pairings repeat. Rotate the other four offsets across two passes, swapping halves of the six-team division. *)
  let pass offset first second remaining =
    List.init 5 (fun i ->
        let at group j = group.((i + j) mod 5) in
        [ (at a 0, at b first); (at a 1, at b second) ]
        @ List.init 3 (fun k -> (at a (k + 2), c.(offset + k)))
        @ List.mapi (fun k j -> (at b j, c.(3 - offset + k))) remaining)
  in
  let singles = pass 0 1 3 [ 0; 2; 4 ] @ pass 3 3 0 [ 1; 2; 4 ] in
  (repeated, singles)

let balance_venues first second =
  let opponents games =
    let table = Hashtbl.create team_count in
    List.iter
      (fun (a, b) ->
        Hashtbl.add table a.id b;
        Hashtbl.add table b.id a)
      games;
    table
  in
  let first_opponents = opponents first
  and second_opponents = opponents second in
  let visited = Hashtbl.create team_count in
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

let rec balanced_pairs = function
  | first :: second :: rest ->
      let first, second = balance_venues first second in
      [ first; second ] :: balanced_pairs rest
  | [] -> []
  | _ -> assert false

let schedule ~start_year ~season_seed teams =
  let teams = List.sort (fun a b -> String.compare a.abbr b.abbr) teams in
  let east, west =
    List.partition (fun (team : team) -> team.conference = East) teams
  in
  let invalid_teams =
    Error
      "The league must have unique teams and divisions of 5, 5 and 6 in each \
       conference"
  in
  if
    not
      (List.for_all (fun team -> Random_stream.valid_key_field team.abbr) teams)
  then Error "Team abbreviations must be nonempty and cannot contain |"
  else if
    not
      (List.length teams = team_count
      && unique (List.map (fun team -> team.id) teams)
      && unique (List.map (fun team -> String.uppercase_ascii team.abbr) teams)
      )
  then invalid_teams
  else
    match (conference_divisions east, conference_divisions west) with
    | None, _ | _, None -> invalid_teams
    | Some east_divisions, Some west_divisions ->
        let rng =
          Random_stream.create
            (Random_stream.derive ~start_year ~season_seed Schedule)
        in
        let league = round_robin (Random_stream.shuffle rng teams) in
        let east_repeated, east_single = conference_rounds rng east_divisions in
        let west_repeated, west_single = conference_rounds rng west_divisions in
        let repeated =
          league @ List.map2 ( @ ) east_repeated west_repeated
          |> Random_stream.shuffle rng |> balanced_pairs
        in
        let reverse =
          List.map (List.map (List.map (fun (a, b) -> (b, a)))) repeated
        in
        let singles =
          List.map2 ( @ ) east_single west_single
          |> Random_stream.shuffle rng |> balanced_pairs
        in
        let half blocks = Random_stream.shuffle rng blocks |> List.concat in
        let first, second =
          match singles with
          | [ a; b; c; d; [ one; two ] ] ->
              let first = half (a :: b :: [ one ] :: repeated) in
              (first, half (c :: d :: [ two ] :: reverse))
          | _ -> assert false
        in
        let days_per_round =
          ((team_count / 2) + games_per_day - 1) / games_per_day
        in
        let games =
          List.mapi
            (fun index round ->
              Random_stream.shuffle rng round
              |> List.mapi (fun slot (home, away) ->
                  let day =
                    (days_per_round * index) + (slot / games_per_day) + 1
                  in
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
