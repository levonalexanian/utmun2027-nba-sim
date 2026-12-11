open Domain
open Domain.Game_types

type calibration = {
  offense_z : float -> float;
  defense_z : float -> float;
  shooting_z : float -> float;
  playmaking_z : float -> float;
  rebounding_z : float -> float;
}

let calibrate (ratings : rating list) =
  let standardize field =
    let values =
      List.map (fun rating -> float (clamp 1 99 (field rating))) ratings
    in
    let mean values =
      List.fold_left ( +. ) 0. values /. float (List.length values)
    in
    match values with
    | [] -> fun _ -> 0.
    | _ ->
        let center = mean values in
        let deviation =
          sqrt
            (mean (List.map (fun x -> (x -. center) *. (x -. center)) values))
        in
        fun value -> clamp (-4.) 4. ((value -. center) /. max 5. deviation)
  in
  {
    offense_z = standardize (fun rating -> rating.offense);
    defense_z = standardize (fun rating -> rating.defense);
    shooting_z = standardize (fun rating -> rating.shooting);
    playmaking_z = standardize (fun rating -> rating.playmaking);
    rebounding_z = standardize (fun rating -> rating.rebounding);
  }

type box = {
  player : player;
  offense : float;
  defense : float;
  shooting : float;
  playmaking : float;
  rebounding : float;
  mutable remaining : int;
  mutable started : bool;
  mutable appeared : bool;
  mutable ticks : int;
  mutable points : int;
  mutable offensive_rebounds : int;
  mutable defensive_rebounds : int;
  mutable assists : int;
  mutable steals : int;
  mutable blocks : int;
  mutable turnovers : int;
  mutable fouls : int;
  mutable field_goals_made : int;
  mutable field_goals_attempted : int;
  mutable threes_made : int;
  mutable threes_attempted : int;
  mutable free_throws_made : int;
  mutable free_throws_attempted : int;
  mutable plus_minus : int;
}

type bench = {
  lineup : lineup;
  roster : box list;
  rotation : box list;
  form : float;
  home_advantage : float;
  mutable score : int;
}

type court = {
  bench : bench;
  active : box list;
  offense : float;
  defense : float;
  rebounding : float;
}

let rating (player : player) dimension development tactics =
  let bonus =
    if development = tactics.development then
      1. +. (float (clamp 0 10 tactics.development_staff) *. 0.2)
    else 0.
  in
  float (clamp 1 99 (dimension player.rating)) +. bonus

let box calibration tactics (player : player) =
  {
    player;
    offense = calibration.offense_z (float (clamp 1 99 player.rating.offense));
    defense =
      calibration.defense_z (rating player (fun r -> r.defense) Defense tactics);
    shooting =
      calibration.shooting_z
        (rating player (fun r -> r.shooting) Shooting tactics);
    playmaking =
      calibration.playmaking_z
        (rating player (fun r -> r.playmaking) Playmaking tactics);
    rebounding =
      calibration.rebounding_z
        (rating player (fun r -> r.rebounding) Rebounding tactics);
    remaining = 0;
    started = false;
    appeared = false;
    ticks = 0;
    points = 0;
    offensive_rebounds = 0;
    defensive_rebounds = 0;
    assists = 0;
    steals = 0;
    blocks = 0;
    turnovers = 0;
    fouls = 0;
    field_goals_made = 0;
    field_goals_attempted = 0;
    threes_made = 0;
    threes_attempted = 0;
    free_throws_made = 0;
    free_throws_attempted = 0;
    plus_minus = 0;
  }

let by_rotation a b =
  let rank (player : player) =
    ( not player.starter,
      Option.value player.rotation_order ~default:max_int,
      -player.rating.overall,
      player.player_id )
  in
  compare (rank a.player) (rank b.player)

let rotation_minutes stage =
  match stage with
  | Regular_season -> [| 35; 34; 33; 31; 30; 23; 20; 15; 11; 8 |]
  | Play_in | Playoffs -> [| 39; 38; 36; 34; 33; 25; 20; 15 |]

let choose_rotation stage roster =
  let healthy =
    List.filter (fun box -> Option.is_none box.player.injury) roster
  in
  let target = Array.length (rotation_minutes stage) in
  let preferred, marked_out =
    List.partition (fun box -> box.player.target_minutes <> Some 0) healthy
  in
  let preferred =
    take target preferred
    @ (drop target preferred
      |> List.filter (fun box -> Option.is_some box.player.target_minutes))
  in
  preferred @ take (max 0 (5 - List.length preferred)) marked_out

let plan_minutes stage rotation =
  let defaults = rotation_minutes stage in
  let weights =
    List.mapi
      (fun index box ->
        let default =
          if index < Array.length defaults then defaults.(index) else 6
        in
        let target =
          match box.player.target_minutes with
          | Some minutes when minutes > 0 -> minutes
          | _ -> default
        in
        (box, float (clamp 1 48 target)))
      rotation
  in
  let priority (box, weight) =
    if box.remaining = 48 then neg_infinity
    else weight /. (float box.remaining +. 0.5)
  in
  for _ = 1 to 240 do
    let selected, _ =
      match weights with
      | [] -> assert false
      | first :: rest ->
          List.fold_left
            (fun best candidate ->
              if priority candidate > priority best then candidate else best)
            first rest
    in
    selected.remaining <- selected.remaining + 1
  done

let bench calibration rng stage ~home (lineup : lineup) =
  let roster =
    List.map (box calibration lineup.tactics) lineup.players
    |> List.sort by_rotation
  in
  let rotation = choose_rotation stage roster in
  if List.length rotation < 5 then
    Error
      (Printf.sprintf "Team %d has fewer than five healthy players"
         lineup.team_id)
  else (
    plan_minutes stage rotation;
    let form = (Random_stream.unit_float rng -. 0.5) *. 0.03 in
    let home_advantage = if home then 0.009 else -0.005 in
    Ok { lineup; roster; rotation; form; home_advantage; score = 0 })

let mean field players =
  List.fold_left (fun sum player -> sum +. field player) 0. players
  /. float (List.length players)

let court bench active =
  List.iter (fun box -> box.appeared <- true) active;
  {
    bench;
    active;
    offense = mean (fun (box : box) -> box.offense) active;
    defense = mean (fun (box : box) -> box.defense) active;
    rebounding = mean (fun (box : box) -> box.rebounding) active;
  }

let available_rotation bench =
  let healthy =
    List.filter (fun box -> Option.is_none box.player.injury) bench.roster
  in
  let eligible = List.filter (fun box -> box.fouls < 6) healthy in
  let rotation = List.filter (fun box -> box.fouls < 6) bench.rotation in
  let reserves =
    List.filter (fun box -> not (List.memq box bench.rotation)) eligible
  in
  let emergency = List.filter (fun box -> box.fouls >= 6) healthy in
  rotation @ take (max 0 (5 - List.length rotation)) (reserves @ emergency)

let put_on_court bench ~minute ~overtime =
  let rotation = available_rotation bench in
  let priority box =
    if overtime then (box.fouls < 6, false, false, box.ticks)
    else
      ( box.fouls < 6,
        box.remaining >= 48 - minute,
        minute = 0 && box.player.starter,
        box.remaining )
  in
  let active =
    List.stable_sort (fun a b -> compare (priority b) (priority a)) rotation
    |> take 5
  in
  List.iter
    (fun box ->
      if not overtime then box.remaining <- max 0 (box.remaining - 1);
      if minute = 0 && not overtime then box.started <- true)
    active;
  court bench active

let replace_disqualified current =
  if List.for_all (fun box -> box.fouls < 6) current.active then current
  else
    let active = List.filter (fun box -> box.fouls < 6) current.active in
    let replacements =
      available_rotation current.bench
      |> List.filter (fun box -> not (List.memq box active))
      |> List.stable_sort (fun a b -> Int.compare b.remaining a.remaining)
      |> List.stable_sort (fun a b -> Bool.compare (b.fouls < 6) (a.fouls < 6))
    in
    court current.bench (active @ take (5 - List.length active) replacements)

let ticks_per_minute = 12

let weight_curve x =
  let root = 1. +. (x /. 8.) in
  let squared = root *. root in
  let fourth = squared *. squared in
  fourth *. fourth

let weighted rng weight players =
  let weights = List.map (fun player -> (player, weight player)) players in
  let total =
    List.fold_left (fun total (_, weight) -> total +. weight) 0. weights
  in
  let rec choose threshold = function
    | [] -> assert false
    | [ (player, _) ] -> player
    | (player, weight) :: rest ->
        if threshold < weight then player else choose (threshold -. weight) rest
  in
  choose (Random_stream.unit_float rng *. total) weights

let chance rng probability = Random_stream.unit_float rng < probability

let score shooting defending player points =
  player.points <- player.points + points;
  shooting.bench.score <- shooting.bench.score + points;
  List.iter
    (fun box -> box.plus_minus <- box.plus_minus + points)
    shooting.active;
  List.iter
    (fun box -> box.plus_minus <- box.plus_minus - points)
    defending.active

let fatigue player =
  let workload = float player.player.recent_minutes in
  let in_game =
    max 0. ((float player.ticks /. float ticks_per_minute) -. 25.)
  in
  clamp 0. 0.024 ((workload *. 0.00024) +. (in_game *. 0.0005))

let usage (box : box) =
  weight_curve
    ((0.151 *. box.offense) +. (0.07 *. box.playmaking) -. (7. *. fatigue box))

let rebounding_weight ~offense (box : box) =
  let positional =
    match box.player.position with
    | PG -> 0.85
    | SG -> 0.95
    | SF -> 1.
    | PF -> 1.20
    | C -> 1.35
  in
  let slope = if offense then 0.32 else 0.22 in
  positional *. weight_curve (box.rebounding *. slope)

let rebound rng offense defense =
  let offensive =
    clamp 0.15 0.38
      (0.265 +. ((offense.rebounding -. defense.rebounding) *. 0.033))
  in
  if chance rng offensive then (
    let player =
      weighted rng (rebounding_weight ~offense:true) offense.active
    in
    player.offensive_rebounds <- player.offensive_rebounds + 1;
    true)
  else (
    (if chance rng 0.94 then
       let player =
         weighted rng (rebounding_weight ~offense:false) defense.active
       in
       player.defensive_rebounds <- player.defensive_rebounds + 1);
    false)

let free_throws rng offense defense shooter attempts =
  let probability = clamp 0.50 0.94 (0.775 +. (shooter.shooting *. 0.047)) in
  shooter.free_throws_attempted <- shooter.free_throws_attempted + attempts;
  let made = ref 0 in
  let last_made = ref false in
  for _ = 1 to attempts do
    last_made := chance rng probability;
    if !last_made then incr made
  done;
  shooter.free_throws_made <- shooter.free_throws_made + !made;
  if !made > 0 then score offense defense shooter !made;
  (not !last_made) && rebound rng offense defense

let foul rng court =
  let eligible = List.filter (fun box -> box.fouls < 6) court.active in
  match eligible with
  | [] -> ()
  | _ ->
      let player =
        weighted rng
          (fun box ->
            match box.player.position with C -> 1.6 | PF -> 1.3 | _ -> 1.)
          eligible
      in
      player.fouls <- player.fouls + 1

let take_three rng tactics shooter =
  let position =
    match shooter.player.position with
    | PG -> 0.43
    | SG -> 0.48
    | SF -> 0.43
    | PF -> 0.37
    | C -> 0.21
  in
  chance rng
    (clamp 0.08 0.74
       (position +. (0.025 *. float (clamp (-2) 2 tactics.three_point_emphasis))))

let shot_probability offense defense (shooter : box) three =
  let tactics = offense.bench.lineup.tactics in
  let focus = defense.bench.lineup.tactics.defensive_focus in
  let coverage =
    match (focus, three) with
    | Interior, false | Perimeter, true -> -0.013
    | Interior, true | Perimeter, false -> 0.009
    | Balanced, _ -> 0.
  in
  let skill =
    if three then
      0.342 +. (shooter.shooting *. 0.019) +. (shooter.offense *. 0.009)
    else 0.524 +. (shooter.offense *. 0.027) +. (shooter.shooting *. 0.010)
  in
  let coaching =
    0.0009
    *. float
         (clamp 0 10 tactics.coaching
         - clamp 0 10 defense.bench.lineup.tactics.coaching)
  in
  clamp 0.11 0.78
    (skill +. coverage +. offense.bench.form +. offense.bench.home_advantage
   +. (0.054 *. offense.offense) +. coaching
    +. (0.007 *. clamp 0. 1. tactics.morale)
    -. (0.051 *. defense.defense) -. fatigue shooter)

let max_foul_shots rng three = if three && chance rng 0.22 then 3 else 2

let rec possession rng offense defense =
  let tactics = offense.bench.lineup.tactics in
  let shooter = weighted rng usage offense.active in
  let turnover_probability =
    clamp 0.08 0.20
      (0.127 +. (defense.defense *. 0.020)
      -. (shooter.playmaking *. 0.015)
      +. (0.55 *. fatigue shooter))
  in
  if chance rng turnover_probability then (
    shooter.turnovers <- shooter.turnovers + 1;
    if chance rng 0.59 then
      let defender =
        weighted rng
          (fun (box : box) -> weight_curve (box.defense *. 0.30))
          defense.active
      in
      defender.steals <- defender.steals + 1)
  else
    let three = take_three rng tactics shooter in
    if chance rng 0.060 then foul rng defense;
    let defense = replace_disqualified defense in
    let retained =
      if
        chance rng
          (clamp 0.02 0.25
             ((if three then 0.051 else 0.150) +. (shooter.offense *. 0.012)))
      then (
        foul rng defense;
        free_throws rng offense
          (replace_disqualified defense)
          shooter (max_foul_shots rng three))
      else (
        shooter.field_goals_attempted <- shooter.field_goals_attempted + 1;
        if three then shooter.threes_attempted <- shooter.threes_attempted + 1;
        if chance rng (shot_probability offense defense shooter three) then (
          shooter.field_goals_made <- shooter.field_goals_made + 1;
          if three then shooter.threes_made <- shooter.threes_made + 1;
          score offense defense shooter (if three then 3 else 2);
          (if chance rng (if three then 0.78 else 0.56) then
             let teammates =
               List.filter (fun player -> player != shooter) offense.active
             in
             let passer =
               weighted rng
                 (fun box -> weight_curve (box.playmaking *. 0.48))
                 teammates
             in
             passer.assists <- passer.assists + 1);
          chance rng (if three then 0.01 else 0.05)
          &&
          (foul rng defense;
           free_throws rng offense (replace_disqualified defense) shooter 1))
        else (
          (if chance rng (if three then 0.035 else 0.176) then
             let defender =
               weighted rng
                 (fun box ->
                   let inside =
                     match box.player.position with
                     | C -> 3.0
                     | PF -> 1.75
                     | _ -> 0.55
                   in
                   inside
                   *. weight_curve
                        ((box.defense *. 0.66) +. (box.rebounding *. 0.12)))
                 defense.active
             in
             defender.blocks <- defender.blocks + 1);
          rebound rng offense defense))
    in
    if retained then possession rng offense (replace_disqualified defense)

let last_look rng home away =
  let offense, defense =
    if home.bench.score < away.bench.score then (home, away) else (away, home)
  in
  let deficit = defense.bench.score - offense.bench.score in
  if deficit >= 1 && deficit <= 3 then (
    let shooter = weighted rng usage offense.active in
    let three = deficit = 3 in
    shooter.field_goals_attempted <- shooter.field_goals_attempted + 1;
    if three then shooter.threes_attempted <- shooter.threes_attempted + 1;
    if chance rng (shot_probability offense defense shooter three *. 0.98) then (
      shooter.field_goals_made <- shooter.field_goals_made + 1;
      if three then shooter.threes_made <- shooter.threes_made + 1;
      score offense defense shooter (if three then 3 else 2)))

let play_segment rng home away ~overtime ~length ~possessions =
  for minute = 0 to length - 1 do
    let home = ref (put_on_court home ~minute ~overtime) in
    let away = ref (put_on_court away ~minute ~overtime) in
    let trips =
      ((minute + 1) * possessions / length) - (minute * possessions / length)
    in
    let ticks = ticks_per_minute / (2 * trips) in
    let play offense defense =
      List.iter
        (fun box -> box.ticks <- box.ticks + ticks)
        (!offense.active @ !defense.active);
      possession rng !offense !defense;
      defense := replace_disqualified !defense
    in
    for _ = 1 to trips do
      if chance rng 0.5 then (
        play home away;
        play away home)
      else (
        play away home;
        play home away)
    done;
    if minute = length - 1 then last_look rng !home !away
  done

let rounded_minutes total roster =
  let base box =
    if box.appeared then max 1 (box.ticks / ticks_per_minute) else 0
  in
  let left = total - List.fold_left (fun sum box -> sum + base box) 0 roster in
  let remainder box = box.ticks mod ticks_per_minute in
  let first =
    if left >= 0 then
      roster
      |> List.filter (fun box -> box.ticks >= ticks_per_minute)
      |> List.stable_sort (fun a b -> Int.compare (remainder b) (remainder a))
      |> take left
    else
      roster
      |> List.filter (fun box -> base box > 1)
      |> List.stable_sort (fun a b -> Int.compare (remainder a) (remainder b))
      |> take (-left)
  in
  List.map
    (fun box ->
      (box, base box + if List.memq box first then Int.compare left 0 else 0))
    roster

let box_score team_id (box, minutes) : box_score =
  let dnp_reason =
    match (minutes, box.player.injury, box.player.target_minutes) with
    | 0, Some description, _ ->
        Some (if String.trim description = "" then "Injury" else description)
    | 0, _, Some 0 -> Some "Rest"
    | 0, _, _ -> Some "Coach's decision"
    | _ -> None
  in
  {
    player_id = box.player.player_id;
    team_id;
    starter = box.started;
    minutes;
    dnp_reason;
    points = box.points;
    offensive_rebounds = box.offensive_rebounds;
    defensive_rebounds = box.defensive_rebounds;
    assists = box.assists;
    steals = box.steals;
    blocks = box.blocks;
    turnovers = box.turnovers;
    fouls = box.fouls;
    field_goals_made = box.field_goals_made;
    field_goals_attempted = box.field_goals_attempted;
    threes_made = box.threes_made;
    threes_attempted = box.threes_attempted;
    free_throws_made = box.free_throws_made;
    free_throws_attempted = box.free_throws_attempted;
    plus_minus = box.plus_minus;
  }

let injury_risk tactics (box : box) =
  let minutes = float box.ticks /. float ticks_per_minute in
  let workload = float (clamp 0 100 box.player.recent_minutes) in
  let durability = float (clamp 1 99 box.player.rating.durability) in
  let management = float (clamp 0 2 tactics.load_management) *. 0.08 in
  let nutrition = float (clamp 0 10 tactics.nutrition) *. 0.009 in
  let stress =
    0.003 +. (0.00043 *. minutes)
    +. (0.0005 *. max 0. (minutes -. 27.))
    +. (0.000085 *. workload)
  in
  stress
  *. (1. +. (0.009 *. (70. -. durability)))
  *. (1. -. management -. nutrition)

let injuries rng bench =
  let healthy =
    List.filter (fun box -> Option.is_none box.player.injury) bench.roster
  in
  let available = ref (List.length healthy - 5) in
  List.filter_map
    (fun box ->
      if
        (not box.appeared) || !available <= 0
        || not (chance rng (injury_risk bench.lineup.tactics box))
      then None
      else (
        decr available;
        let severity = Random_stream.unit_float rng in
        let description, minimum, range =
          if severity < 0.64 then ("Day-to-day soreness", 1, 3)
          else if severity < 0.91 then ("Sprain", 4, 6)
          else if severity < 0.985 then ("Muscle strain", 10, 11)
          else ("Major sprain", 21, 25)
        in
        Some
          {
            Injury.player_id = box.player.player_id;
            description;
            games_out = minimum + Random_stream.below rng range;
          }))
    healthy

let simulate_game ~calibration ~seed ~stage ~(home : lineup) ~(away : lineup) =
  let player_ids (lineup : lineup) =
    List.map (fun (player : player) -> player.player_id) lineup.players
  in
  if
    home.team_id = away.team_id
    || not (unique (player_ids home @ player_ids away))
  then Error "The teams and all players in a matchup must be distinct"
  else
    let rng = Random_stream.create seed in
    match bench calibration rng stage ~home:true home with
    | Error _ as error -> error
    | Ok home -> (
        match bench calibration rng stage ~home:false away with
        | Error _ as error -> error
        | Ok away ->
            let pace =
              clamp (-2) 2 home.lineup.tactics.pace
              + clamp (-2) 2 away.lineup.tactics.pace
            in
            let pace_adjustment =
              (pace / 2)
              + if pace mod 2 <> 0 && chance rng 0.5 then compare pace 0 else 0
            in
            let pace_noise_a = Random_stream.below rng 7 - 3 in
            let pace_noise_b = Random_stream.below rng 7 - 3 in
            let possessions =
              100 + pace_adjustment + pace_noise_a + pace_noise_b
              - if stage = Regular_season then 0 else 2
            in
            play_segment rng home away ~overtime:false ~length:48 ~possessions;
            let overtime_periods = ref 0 in
            while home.score = away.score do
              incr overtime_periods;
              let possessions = 9 + Random_stream.below rng 4 in
              play_segment rng home away ~overtime:true ~length:5 ~possessions
            done;
            let home_injuries = injuries rng home in
            let away_injuries = injuries rng away in
            Ok
              {
                home_score = home.score;
                away_score = away.score;
                overtime_periods = !overtime_periods;
                box_scores =
                  (let total = 240 + (!overtime_periods * 25) in
                   List.map
                     (box_score home.lineup.team_id)
                     (rounded_minutes total home.roster)
                   @ List.map
                       (box_score away.lineup.team_id)
                       (rounded_minutes total away.roster));
                injuries = home_injuries @ away_injuries;
              })
