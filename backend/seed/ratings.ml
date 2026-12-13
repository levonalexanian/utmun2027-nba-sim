open Value

let salary_tier = function
  | Int usd when usd >= 30_000_000 -> 4
  | Int usd when usd >= 15_000_000 -> 3
  | Int usd when usd >= 5_000_000 -> 2
  | _ -> 1

(* Matches JavaScript Math.round, which rounds halves toward positive infinity. *)
let js_round value =
  let floor = Float.floor value in
  if value -. floor >= 0.5 then floor +. 1. else floor

let rating value = Float.to_int (Float.max 1. (Float.min 99. (js_round value)))

let overall ~offense ~defense ~shooting ~playmaking ~rebounding ~durability =
  rating
    (Float.of_int
       ((29 * offense) + (20 * defense) + (17 * shooting) + (17 * playmaking)
      + (12 * rebounding) + (5 * durability))
    /. 100.)

let first_year = List.hd Inputs.history_years
let season_weight year = Float.of_int (year - first_year + 1)

let nba_ratings seasons draft_year =
  let weighted field =
    List.fold_left
      (fun sum row ->
        sum +. (season_weight (int row "seasonYear") *. float row field))
      0. seasons
  in
  let years = Float.of_int (List.length Inputs.history_years) in
  let total field = weighted field /. years in
  let minutes = total "minutes" in
  let per36 field prior =
    ((36. *. total field) +. (300. *. prior)) /. (minutes +. 300.)
  in
  let attempts =
    total "fieldGoalsAttempted" +. (0.44 *. total "freeThrowsAttempted")
  in
  let true_shooting = (total "points" +. 112.) /. (2. *. (attempts +. 100.)) in
  let three_pct =
    (total "threesMade" +. 35.) /. (total "threesAttempted" +. 100.)
  in
  let free_throw_pct =
    (total "freeThrowsMade" +. 37.5) /. (total "freeThrowsAttempted" +. 50.)
  in
  let first_observed =
    List.fold_left
      (fun low row -> min low (int row "seasonYear"))
      max_int seasons
  in
  let first_eligible =
    max first_year
      (min first_observed (Option.value draft_year ~default:first_observed))
  in
  let weight =
    List.fold_left
      (fun sum year ->
        if year >= first_eligible then sum +. season_weight year else sum)
      0. Inputs.history_years
  in
  let availability =
    List.fold_left
      (fun sum row ->
        sum
        +. season_weight (int row "seasonYear")
           *. Float.min 1. (float row "games" /. 82.))
      0. seasons
    /. weight
  in
  let playmaking =
    48.
    +. ((432. *. weighted "assists") -. (180. *. weighted "turnovers") +. 37275.)
       /. (2. *. (weighted "minutes" +. 1500.))
  in
  let offense =
    rating
      (50.
      +. (1.5 *. (per36 "points" 14. -. 12.))
      +. (125. *. (true_shooting -. 0.53)))
  in
  let defense =
    rating
      (45.
      +. (13. *. per36 "steals" 1.)
      +. (11. *. per36 "blocks" 0.55)
      +. (1.25 *. per36 "defensiveRebounds" 4.3))
  in
  let shooting =
    rating
      (48.
      +. (155. *. (three_pct -. 0.30))
      +. (80. *. (free_throw_pct -. 0.65))
      +. (2.5 *. Float.min (per36 "threesAttempted" 3.5) 12.))
  in
  let playmaking = rating playmaking in
  let rebounding =
    rating
      (32.
      +. (4. *. per36 "offensiveRebounds" 1.2)
      +. (4.8 *. per36 "defensiveRebounds" 4.3))
  in
  let durability = rating (35. +. (65. *. availability)) in
  (offense, defense, shooting, playmaking, rebounding, durability)

let position_priors = function
  | "PG" -> [ 58; 54; 61; 66; 43 ]
  | "SG" -> [ 59; 55; 63; 55; 46 ]
  | "SF" -> [ 58; 58; 58; 54; 52 ]
  | "PF" -> [ 56; 61; 53; 49; 61 ]
  | "C" -> [ 55; 64; 44; 47; 66 ]
  | position -> invalid_arg ("Unknown position " ^ position)

let projected_ratings position rank =
  let bonus =
    match rank with None -> 0 | Some rank -> max 0 (15 - ((rank - 1) / 4))
  in
  match
    List.map
      (fun value -> rating (Float.of_int (value + bonus)))
      (position_priors position)
  with
  | [ offense; defense; shooting; playmaking; rebounding ] ->
      (offense, defense, shooting, playmaking, rebounding, 70)
  | _ -> assert false

let player_ratings player seasons scouting_rank : row =
  let basis, (offense, defense, shooting, playmaking, rebounding, durability) =
    if seasons = [] then
      let rank =
        match scouting_rank with
        | Some rank -> Some rank
        | None -> int_opt player "draftPickNumber"
      in
      ("PROJECTION", projected_ratings (text player "position") rank)
    else ("NBA_STATS", nba_ratings seasons (int_opt player "draftYear"))
  in
  [
    ("basis", Text basis);
    ("offense", Int offense);
    ("defense", Int defense);
    ("shooting", Int shooting);
    ("playmaking", Int playmaking);
    ("rebounding", Int rebounding);
    ("durability", Int durability);
    ( "overall",
      Int
        (overall ~offense ~defense ~shooting ~playmaking ~rebounding ~durability)
    );
  ]
