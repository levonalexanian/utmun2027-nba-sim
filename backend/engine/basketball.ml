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

type player_state = {
  player : player;
  offense : float;
  defense : float;
  shooting : float;
  playmaking : float;
  rebounding : float;
  mutable remaining_ticks : int;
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

type team_state = {
  lineup : lineup;
  roster : player_state list;
  rotation : player_state list;
  form : float;
  home_advantage : float;
  mutable score : int;
  mutable stint : player_state list;
}

type on_court_lineup = {
  team_state : team_state;
  active : player_state list;
  offense : float;
  defense : float;
  rebounding : float;
}

let create_player calibration tactics (player : player) =
  let rating standardize plan value =
    let base = standardize (float (clamp 1 99 value)) in
    let bonus =
      0.04 +. (0.008 *. float (clamp 0 10 tactics.development_staff))
    in
    let share =
      if tactics.development = General then 0.25
      else if tactics.development = plan then 1.
      else 0.
    in
    clamp (-4.) 4. (base +. (share *. bonus))
  in
  {
    player;
    offense = calibration.offense_z (float (clamp 1 99 player.rating.offense));
    defense = rating calibration.defense_z Defense player.rating.defense;
    shooting = rating calibration.shooting_z Shooting player.rating.shooting;
    playmaking =
      rating calibration.playmaking_z Playmaking player.rating.playmaking;
    rebounding =
      rating calibration.rebounding_z Rebounding player.rating.rebounding;
    remaining_ticks = 0;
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

let lineup_size = 5
let regulation_minutes = 48
let overtime_minutes = 5
let ticks_per_minute = 12
let regulation_ticks = regulation_minutes * ticks_per_minute
let regular_rotation_weights = [| 35; 34; 33; 31; 30; 23; 20; 15; 11; 8 |]
let postseason_rotation_weights = [| 39; 38; 36; 34; 33; 25; 20; 15 |]

let rotation_weights = function
  | Regular_season -> regular_rotation_weights
  | Play_in | Playoffs -> postseason_rotation_weights

let choose_rotation weights roster =
  let healthy =
    List.filter (fun state -> Option.is_none state.player.injury) roster
  in
  let target = Array.length weights in
  let preferred, marked_out =
    List.partition (fun state -> state.player.target_minutes <> Some 0) healthy
  in
  let preferred =
    List.take target preferred
    @ (List.drop target preferred
      |> List.filter (fun state -> Option.is_some state.player.target_minutes))
  in
  preferred @ List.take (max 0 (lineup_size - List.length preferred)) marked_out

let plan_minutes defaults rotation =
  let weights =
    List.mapi
      (fun index state ->
        let opening = index < lineup_size in
        if opening then state.remaining_ticks <- ticks_per_minute;
        let limit =
          if opening then regulation_minutes else regulation_minutes - 1
        in
        match state.player.target_minutes with
        | Some minutes when minutes > 0 ->
            (state, min limit minutes, true, limit)
        | _ -> (state, defaults.(index), false, limit))
      rotation
  in
  let priority (state, weight, explicit, limit) =
    let minutes = state.remaining_ticks / ticks_per_minute in
    let tier =
      if minutes >= limit then 0
      else if not explicit then 2
      else if minutes < weight then 3
      else 1
    in
    (tier, float weight /. (float minutes +. 0.5))
  in
  for _ = 1 to (regulation_minutes - 1) * lineup_size do
    let selected, _, _, _ =
      List.fold_left
        (fun best candidate ->
          if priority candidate > priority best then candidate else best)
        (List.hd weights) (List.tl weights)
    in
    selected.remaining_ticks <- selected.remaining_ticks + ticks_per_minute
  done

let create_team calibration rng stage ~home (lineup : lineup) =
  let roster =
    List.map (create_player calibration lineup.tactics) lineup.players
    |> List.sort by_rotation
  in
  let weights = rotation_weights stage in
  let rotation = choose_rotation weights roster in
  let invalid_target (player : player) =
    Option.fold ~none:false
      ~some:(fun minutes -> minutes < 0 || minutes > regulation_minutes)
      player.target_minutes
  in
  if List.exists invalid_target lineup.players then
    Error "Target minutes must be between 0 and 48"
  else if List.length rotation < lineup_size then
    Error
      (Printf.sprintf "Team %d has fewer than five healthy players"
         lineup.team_id)
  else (
    plan_minutes weights rotation;
    let form = (Random_stream.unit_float rng -. 0.5) *. 0.03 in
    let home_advantage = if home then 0.009 else -0.005 in
    Ok { lineup; roster; rotation; form; home_advantage; score = 0; stint = [] })

let mean field players =
  List.fold_left (fun sum player -> sum +. field player) 0. players
  /. float (List.length players)

let enter_court team_state active =
  {
    team_state;
    active;
    offense = mean (fun (state : player_state) -> state.offense) active;
    defense = mean (fun (state : player_state) -> state.defense) active;
    rebounding = mean (fun (state : player_state) -> state.rebounding) active;
  }

let eligible player = player.fouls < 6

let available_rotation team =
  let rotation = List.filter eligible team.rotation in
  let needed = lineup_size - List.length rotation in
  if needed <= 0 then rotation
  else
    let reserves, emergency =
      List.filter
        (fun state ->
          Option.is_none state.player.injury && not (List.memq state rotation))
        team.roster
      |> List.partition eligible
    in
    let playable, rested =
      List.partition
        (fun state -> state.player.target_minutes <> Some 0)
        reserves
    in
    rotation @ List.take needed (playable @ rested @ emergency)

let best_five priority rotation =
  List.stable_sort (fun a b -> compare (priority b) (priority a)) rotation
  |> List.take lineup_size

let put_on_court team ~minute ~overtime =
  let rotation = available_rotation team in
  let active =
    if overtime then best_five (fun player -> player.ticks) rotation
    else if minute = 0 then (
      let opening = List.take lineup_size rotation in
      List.iter (fun player -> player.started <- true) opening;
      opening)
    else
      let clock = regulation_ticks - (minute * ticks_per_minute) in
      let closers =
        best_five (fun player -> player.ticks + player.remaining_ticks) rotation
      in
      let reserve =
        List.fold_left
          (fun n player ->
            min n
              (if List.memq player closers then player.remaining_ticks
               else clock - player.remaining_ticks))
          (4 * ticks_per_minute) rotation
        |> max 0
      in
      let priority player =
        let remaining =
          player.remaining_ticks
          - if List.memq player closers then reserve else 0
        in
        if clock = reserve then (List.memq player closers, false, false, 0)
        else
          ( remaining >= clock - reserve,
            remaining > 0,
            minute mod 4 <> 0 && List.memq player team.stint,
            remaining )
      in
      best_five priority rotation
  in
  team.stint <- active;
  enter_court team active

let replace_disqualified current =
  if List.for_all eligible current.active then current
  else
    let active = List.filter eligible current.active in
    let replacements =
      available_rotation current.team_state
      |> List.filter (fun player -> not (List.memq player active))
      |> List.stable_sort (fun a b ->
          Int.compare b.remaining_ticks a.remaining_ticks)
    in
    enter_court current.team_state
      (active @ List.take (lineup_size - List.length active) replacements)

let elapse ~overtime ~ticks lineup =
  List.iter
    (fun player ->
      if ticks > 0 then player.appeared <- true;
      player.ticks <- player.ticks + ticks;
      if not overtime then
        player.remaining_ticks <- max 0 (player.remaining_ticks - ticks))
    lineup.active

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
  shooting.team_state.score <- shooting.team_state.score + points;
  List.iter
    (fun state ->
      state.appeared <- true;
      state.plus_minus <- state.plus_minus + points)
    shooting.active;
  List.iter
    (fun state ->
      state.appeared <- true;
      state.plus_minus <- state.plus_minus - points)
    defending.active

let fatigue player =
  let workload = float player.player.recent_minutes in
  let in_game =
    max 0. ((float player.ticks /. float ticks_per_minute) -. 25.)
  in
  clamp 0. 0.024 ((workload *. 0.00024) +. (in_game *. 0.0005))

let usage (state : player_state) =
  weight_curve
    ((0.151 *. state.offense) +. (0.07 *. state.playmaking)
    -. (7. *. fatigue state))

let rebounding_weight ~offense (state : player_state) =
  let positional =
    match state.player.position with
    | PG -> 0.85
    | SG -> 0.95
    | SF -> 1.
    | PF -> 1.20
    | C -> 1.35
  in
  let slope = if offense then 0.32 else 0.22 in
  positional *. weight_curve (state.rebounding *. slope)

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

let foul rng on_court_lineup =
  let eligible = List.filter eligible on_court_lineup.active in
  match eligible with
  | [] -> ()
  | _ ->
      let player =
        weighted rng
          (fun state ->
            match state.player.position with C -> 1.6 | PF -> 1.3 | _ -> 1.)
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

let shot_probability offense defense (shooter : player_state) three =
  let tactics = offense.team_state.lineup.tactics in
  let focus = defense.team_state.lineup.tactics.defensive_focus in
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
         - clamp 0 10 defense.team_state.lineup.tactics.coaching)
  in
  clamp 0.11 0.78
    (skill +. coverage +. offense.team_state.form
   +. offense.team_state.home_advantage +. (0.054 *. offense.offense)
   +. coaching
    +. (0.007 *. clamp 0. 1. tactics.morale)
    -. (0.051 *. defense.defense) -. fatigue shooter)

let credit_turnover rng defense shooter =
  shooter.turnovers <- shooter.turnovers + 1;
  if chance rng 0.59 then
    let defender =
      weighted rng
        (fun (state : player_state) -> weight_curve (state.defense *. 0.30))
        defense.active
    in
    defender.steals <- defender.steals + 1

let foul_shots rng offense defense shooter attempts =
  foul rng defense;
  let defense = replace_disqualified defense in
  let retained = free_throws rng offense defense shooter attempts in
  (defense, retained)

let field_goal rng offense defense shooter three =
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
           (fun state -> weight_curve (state.playmaking *. 0.48))
           teammates
       in
       passer.assists <- passer.assists + 1);
    if chance rng (if three then 0.01 else 0.05) then
      foul_shots rng offense defense shooter 1
    else (defense, false))
  else (
    (if chance rng (if three then 0.035 else 0.176) then
       let defender =
         weighted rng
           (fun state ->
             let inside =
               match state.player.position with
               | C -> 3.0
               | PF -> 1.75
               | _ -> 0.55
             in
             inside
             *. weight_curve
                  ((state.defense *. 0.66) +. (state.rebounding *. 0.12)))
           defense.active
       in
       defender.blocks <- defender.blocks + 1);
    let retained = rebound rng offense defense in
    (defense, retained))

let rec possession rng ~closing offense defense =
  let tactics = offense.team_state.lineup.tactics in
  let shooter = weighted rng usage offense.active in
  let turnover_probability =
    clamp 0.08 0.20
      (0.127 +. (defense.defense *. 0.020)
      -. (shooter.playmaking *. 0.015)
      +. (0.55 *. fatigue shooter))
  in
  if chance rng turnover_probability then (
    credit_turnover rng defense shooter;
    defense)
  else
    let deficit = defense.team_state.score - offense.team_state.score in
    let three =
      if closing && deficit >= 1 && deficit <= 3 then deficit = 3
      else take_three rng tactics shooter
    in
    if chance rng 0.060 then foul rng defense;
    let defense = replace_disqualified defense in
    let defense, retained =
      if
        chance rng
          (clamp 0.02 0.25
             ((if three then 0.038 else 0.150) +. (shooter.offense *. 0.012)))
      then foul_shots rng offense defense shooter (if three then 3 else 2)
      else field_goal rng offense defense shooter three
    in
    if retained && not closing then
      possession rng ~closing:false offense defense
    else defense

let play_segment rng home away ~overtime ~length ~possessions =
  let home_first = chance rng 0.5 in
  for minute = 0 to length - 1 do
    let home = ref (put_on_court home ~minute ~overtime) in
    let away = ref (put_on_court away ~minute ~overtime) in
    let first, second = if home_first then (home, away) else (away, home) in
    let trips =
      ((minute + 1) * possessions / length) - (minute * possessions / length)
    in
    let ticks = ticks_per_minute / (2 * trips) in
    let play ~closing offense defense =
      elapse ~overtime ~ticks !offense;
      elapse ~overtime ~ticks !defense;
      defense := possession rng ~closing !offense !defense
    in
    for trip = 1 to trips do
      play ~closing:false first second;
      play ~closing:(minute = length - 1 && trip = trips) second first
    done
  done

let participated state =
  state.appeared || state.points > 0
  || state.offensive_rebounds > 0
  || state.defensive_rebounds > 0
  || state.assists > 0 || state.steals > 0 || state.blocks > 0
  || state.turnovers > 0 || state.fouls > 0
  || state.field_goals_attempted > 0
  || state.free_throws_attempted > 0

let rounded_minutes total roster =
  let base state =
    if participated state then max 1 (state.ticks / ticks_per_minute) else 0
  in
  let left =
    total - List.fold_left (fun sum state -> sum + base state) 0 roster
  in
  let remainder state = state.ticks mod ticks_per_minute in
  let first =
    if left >= 0 then
      roster
      |> List.filter (fun state -> state.ticks >= ticks_per_minute)
      |> List.stable_sort (fun a b -> Int.compare (remainder b) (remainder a))
      |> List.take left
    else
      roster
      |> List.filter (fun state -> base state > 1)
      |> List.stable_sort (fun a b -> Int.compare (remainder a) (remainder b))
      |> List.take (-left)
  in
  List.map
    (fun state ->
      ( state,
        base state + if List.memq state first then Int.compare left 0 else 0 ))
    roster

let box_score team_id (state, minutes) : box_score =
  let dnp_reason =
    match (minutes, state.player.injury, state.player.target_minutes) with
    | 0, Some description, _ ->
        Some (if String.trim description = "" then "Injury" else description)
    | 0, _, Some 0 -> Some "Rest"
    | 0, _, _ -> Some "Coach's decision"
    | _ -> None
  in
  {
    player_id = state.player.player_id;
    team_id;
    starter = state.started;
    minutes;
    dnp_reason;
    points = state.points;
    offensive_rebounds = state.offensive_rebounds;
    defensive_rebounds = state.defensive_rebounds;
    assists = state.assists;
    steals = state.steals;
    blocks = state.blocks;
    turnovers = state.turnovers;
    fouls = state.fouls;
    field_goals_made = state.field_goals_made;
    field_goals_attempted = state.field_goals_attempted;
    threes_made = state.threes_made;
    threes_attempted = state.threes_attempted;
    free_throws_made = state.free_throws_made;
    free_throws_attempted = state.free_throws_attempted;
    plus_minus = state.plus_minus;
  }

let injury_risk tactics (state : player_state) =
  let minutes = float state.ticks /. float ticks_per_minute in
  let workload = float (clamp 0 100 state.player.recent_minutes) in
  let durability = float (clamp 1 99 state.player.rating.durability) in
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

let injuries rng team =
  let healthy =
    List.filter (fun state -> Option.is_none state.player.injury) team.roster
  in
  let available = List.length healthy - lineup_size in
  let candidates =
    List.filter
      (fun player ->
        participated player
        && chance rng (injury_risk team.lineup.tactics player))
      healthy
  in
  let selected =
    if available = 0 then []
    else if List.length candidates > available then
      List.take available (Random_stream.shuffle rng candidates)
    else candidates
  in
  List.map
    (fun player ->
      let severity = Random_stream.unit_float rng in
      let description, minimum, range =
        if severity < 0.64 then ("Day-to-day soreness", 1, 3)
        else if severity < 0.91 then ("Sprain", 4, 6)
        else if severity < 0.985 then ("Muscle strain", 10, 11)
        else ("Major sprain", 21, 25)
      in
      {
        Injury.player_id = player.player.player_id;
        description;
        games_out = minimum + Random_stream.below rng range;
      })
    selected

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
    match create_team calibration rng stage ~home:true home with
    | Error _ as error -> error
    | Ok home -> (
        match create_team calibration rng stage ~home:false away with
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
            play_segment rng home away ~overtime:false
              ~length:regulation_minutes ~possessions;
            let overtime_periods = ref 0 in
            while home.score = away.score do
              incr overtime_periods;
              let possessions = 9 + Random_stream.below rng 4 in
              play_segment rng home away ~overtime:true ~length:overtime_minutes
                ~possessions
            done;
            let home_injuries = injuries rng home in
            let away_injuries = injuries rng away in
            Ok
              {
                home_score = home.score;
                away_score = away.score;
                overtime_periods = !overtime_periods;
                box_scores =
                  (let total =
                     lineup_size
                     * (regulation_minutes
                       + (!overtime_periods * overtime_minutes))
                   in
                   List.map
                     (box_score home.lineup.team_id)
                     (rounded_minutes total home.roster)
                   @ List.map
                       (box_score away.lineup.team_id)
                       (rounded_minutes total away.roster));
                injuries = home_injuries @ away_injuries;
              })
