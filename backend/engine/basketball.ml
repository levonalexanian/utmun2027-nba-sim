open Domain

type box = {
  player : player;
  offense : float;
  defense : float;
  shooting : float;
  playmaking : float;
  rebounding : float;
  mutable remaining : int;
  mutable started : bool;
  mutable minutes : int;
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
  defense : float;
  rebounding : float;
}

let rating player dimension development tactics =
  let bonus =
    if development = tactics.development then
      1. +. (float tactics.development_staff *. 0.2)
    else 0.
  in
  float (clamp 1 99 (dimension player.rating)) +. bonus

let box tactics (player : player) =
  {
    player;
    offense = float (clamp 1 99 player.rating.offense);
    defense = rating player (fun r -> r.defense) Defense tactics;
    shooting = rating player (fun r -> r.shooting) Shooting tactics;
    playmaking = rating player (fun r -> r.playmaking) Playmaking tactics;
    rebounding = rating player (fun r -> r.rebounding) Rebounding tactics;
    remaining = 0;
    started = false;
    minutes = 0;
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
    List.take target preferred
    @ (List.drop target preferred
      |> List.filter (fun box -> Option.is_some box.player.target_minutes))
  in
  preferred @ List.take (max 0 (5 - List.length preferred)) marked_out

let plan_minutes stage tactics rotation =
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
        let rest =
          if stage = Regular_season && box.player.recent_minutes > 34 then
            clamp 0 2 tactics.load_management
          else 0
        in
        (box, float (clamp 1 48 (target - rest))))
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

let bench rng stage ~home lineup =
  let roster =
    List.map (box lineup.tactics) lineup.players |> List.sort by_rotation
  in
  let rotation = choose_rotation stage roster in
  if List.length rotation < 5 then
    Error
      (Printf.sprintf "Team %d has fewer than five healthy players"
         lineup.team_id)
  else (
    plan_minutes stage lineup.tactics rotation;
    let form = (Random_stream.unit_float rng -. 0.5) *. 0.07 in
    let home_advantage = if home then 0.009 else -0.005 in
    Ok { lineup; roster; rotation; form; home_advantage; score = 0 })

let mean field players =
  List.fold_left (fun sum player -> sum +. field player) 0. players
  /. float (List.length players)

let put_on_court bench ~minute ~overtime =
  let active =
    if overtime then
      List.stable_sort
        (fun a b -> Int.compare b.minutes a.minutes)
        bench.rotation
      |> List.take 5
    else
      let eligible =
        List.filter (fun box -> box.remaining > 0) bench.rotation
      in
      let priority box =
        ( box.remaining = 48 - minute,
          minute = 0 && box.player.starter,
          box.remaining )
      in
      List.stable_sort (fun a b -> compare (priority b) (priority a)) eligible
      |> List.take 5
  in
  List.iter
    (fun box ->
      if not overtime then box.remaining <- box.remaining - 1;
      if minute = 0 && not overtime then box.started <- true;
      box.minutes <- box.minutes + 1)
    active;
  {
    bench;
    active;
    defense = mean (fun (box : box) -> box.defense) active;
    rebounding = mean (fun (box : box) -> box.rebounding) active;
  }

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
  let in_game = float (max 0 (player.minutes - 25)) in
  clamp 0. 0.024 ((workload *. 0.00024) +. (in_game *. 0.0005))

let usage box =
  exp
    (((box.offense -. 60.) /. 46.)
    +. ((box.playmaking -. 60.) /. 180.)
    -. (7. *. fatigue box))

let rebounding_weight ~offense (box : box) =
  let positional =
    match box.player.position with
    | PG -> 0.8
    | SG -> 0.9
    | SF -> 1.
    | PF -> 1.23
    | C -> 1.43
  in
  let attack = if offense then 31. else 45. in
  positional *. exp ((box.rebounding -. 60.) /. attack)

let rebound rng offense defense =
  let offensive =
    clamp 0.15 0.38
      (0.265 +. ((offense.rebounding -. defense.rebounding) *. 0.003))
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
  let probability =
    clamp 0.50 0.94 (0.768 +. ((shooter.shooting -. 61.) *. 0.004))
  in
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
        weighted rng (fun (box : box) -> 1. +. (box.defense /. 90.)) eligible
      in
      player.fouls <- player.fouls + 1

let take_three rng tactics shooter =
  let position =
    match shooter.player.position with
    | PG -> 0.45
    | SG -> 0.49
    | SF -> 0.44
    | PF -> 0.39
    | C -> 0.23
  in
  chance rng
    (clamp 0.08 0.74
       (position
       +. ((shooter.shooting -. 61.) *. 0.0035)
       +. (0.025 *. float (clamp (-2) 2 tactics.three_point_emphasis))))

let shot_probability offense defense shooter three =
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
      0.349
      +. ((shooter.shooting -. 61.) *. 0.0026)
      +. ((shooter.offense -. 61.) *. 0.0009)
    else
      0.546
      +. ((shooter.offense -. 61.) *. 0.0026)
      +. ((shooter.shooting -. 61.) *. 0.0007)
  in
  let coaching =
    0.0015
    *. float
         (clamp 0 10 tactics.coaching
         - clamp 0 10 defense.bench.lineup.tactics.coaching)
  in
  clamp 0.11 0.78
    (skill +. coverage +. offense.bench.form +. offense.bench.home_advantage
   +. coaching
    +. (0.007 *. clamp 0. 1. tactics.morale)
    -. (0.00155 *. (defense.defense -. 65.))
    -. fatigue shooter)

let max_foul_shots rng three = if three && chance rng 0.22 then 3 else 2

let rec possession rng offense defense =
  let tactics = offense.bench.lineup.tactics in
  let shooter = weighted rng usage offense.active in
  let turnover_probability =
    clamp 0.08 0.20
      (0.127
      +. ((defense.defense -. 65.) *. 0.0012)
      -. ((shooter.playmaking -. 60.) *. 0.0014)
      +. (0.55 *. fatigue shooter))
  in
  if chance rng turnover_probability then (
    shooter.turnovers <- shooter.turnovers + 1;
    if chance rng 0.59 then
      let defender =
        weighted rng
          (fun (box : box) -> exp ((box.defense -. 60.) /. 29.))
          defense.active
      in
      defender.steals <- defender.steals + 1)
  else
    let three = take_three rng tactics shooter in
    let retained =
      if chance rng (if three then 0.071 else 0.154) then (
        foul rng defense;
        free_throws rng offense defense shooter (max_foul_shots rng three))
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
                 (fun box -> exp ((box.playmaking -. 60.) /. 19.))
                 teammates
             in
             passer.assists <- passer.assists + 1);
          chance rng (if three then 0.01 else 0.05)
          &&
          (foul rng defense;
           free_throws rng offense defense shooter 1))
        else (
          (if chance rng (if three then 0.045 else 0.16) then
             let defender =
               weighted rng
                 (fun box ->
                   let inside =
                     match box.player.position with C | PF -> 1.9 | _ -> 1.
                   in
                   inside *. exp ((box.defense -. 60.) /. 27.))
                 defense.active
             in
             defender.blocks <- defender.blocks + 1);
          rebound rng offense defense))
    in
    if retained then possession rng offense defense

let play_segment rng home away ~overtime ~length ~possessions =
  for minute = 0 to length - 1 do
    let home = put_on_court home ~minute ~overtime in
    let away = put_on_court away ~minute ~overtime in
    let trips =
      ((minute + 1) * possessions / length) - (minute * possessions / length)
    in
    for _ = 1 to trips do
      if chance rng 0.5 then (
        possession rng home away;
        possession rng away home)
      else (
        possession rng away home;
        possession rng home away)
    done
  done

let box_score team_id box : box_score =
  let dnp_reason =
    match (box.minutes, box.player.injury, box.player.target_minutes) with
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
    minutes = box.minutes;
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
  let minutes = float box.minutes in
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
        box.minutes = 0 || !available <= 0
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
            player_id = box.player.player_id;
            description;
            games_out = minimum + Random_stream.below rng range;
          }))
    healthy

let simulate_game ~seed ~stage ~(home : lineup) ~(away : lineup) =
  let player_ids (lineup : lineup) =
    List.map (fun (player : player) -> player.player_id) lineup.players
  in
  if
    home.team_id = away.team_id
    || not (unique (player_ids home @ player_ids away))
  then Error "The teams and all players in a matchup must be distinct"
  else
    let rng = Random_stream.create seed in
    match bench rng stage ~home:true home with
    | Error _ as error -> error
    | Ok home -> (
        match bench rng stage ~home:false away with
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
                  List.map (box_score home.lineup.team_id) home.roster
                  @ List.map (box_score away.lineup.team_id) away.roster;
                injuries = home_injuries @ away_injuries;
              })
