open Domain
open Domain.Postseason_types
open Domain.Lottery_types

let prefix = function East -> "E-" | West -> "W-"
let play_in_last_day = 3
let play_in_games = 6
let decider = "8-SEED"

let play_in_day slot =
  if String.ends_with ~suffix:decider slot then play_in_last_day else 1

let series_games = 7
let series_spacing = 2
let wins_to_clinch = 4

let round_series =
  [
    (First_round, 8);
    (Conference_semifinals, 4);
    (Conference_finals, 2);
    (Finals, 1);
  ]

let play_in_openers = ("7-8", "9-10")

let qualifying_slots conference =
  (prefix conference ^ fst play_in_openers, prefix conference ^ decider)

let opening_pairs = [ ("SF1", ((1, 8), (4, 5))); ("SF2", ((2, 7), (3, 6))) ]
let pairing (a, b) = Printf.sprintf "%d-%d" a b

let semifinal_feeders =
  List.map (fun (name, (a, b)) -> (name, (pairing a, pairing b))) opening_pairs

let conference_final_feeders = ("SF1", "SF2")
let finals_feeders = ("E-CF", "W-CF")

let conference_feeders conference entries =
  let slot name = prefix conference ^ name in
  List.map (fun (target, (a, b)) -> (slot target, (slot a, slot b))) entries

let feeder_graph entries =
  List.concat_map
    (fun conference -> conference_feeders conference entries)
    [ East; West ]

let play_in_feeders = feeder_graph [ (decider, play_in_openers) ]

let playoff_feeders =
  feeder_graph (semifinal_feeders @ [ ("CF", conference_final_feeders) ])
  @ [ ("FINALS", finals_feeders) ]

let opening_play_in conference seeds =
  if List.length seeds < 10 || not (unique seeds) then
    Error "Play-in requires at least ten distinct conference seeds"
  else
    let game suffix home away =
      {
        slot = prefix conference ^ suffix;
        home_id = List.nth seeds (home - 1);
        away_id = List.nth seeds (away - 1);
      }
    in
    let upper, lower = play_in_openers in
    Ok [ game upper 7 8; game lower 9 10 ]

let deciding_play_in conference games winners =
  let opening_result suffix =
    let slot = prefix conference ^ suffix in
    let matchups =
      List.filter (fun (game : postseason_game) -> game.slot = slot) games
    in
    let results =
      List.filter_map
        (fun (key, id) -> if key = slot then Some id else None)
        winners
    in
    match (matchups, results) with
    | [ game ], [] -> Ok (game, None)
    | [ game ], [ winner ] when winner = game.home_id || winner = game.away_id
      ->
        Ok (game, Some winner)
    | [ _ ], [ _ ] -> Error "Play-in winner is outside its matchup"
    | [ _ ], _ -> Error "An opening play-in game has more than one result"
    | _ -> Error "Each opening play-in slot must have exactly one matchup"
  in
  let ( let* ) = Result.bind in
  let upper, lower = play_in_openers in
  let* upper, upper_winner = opening_result upper in
  let* lower, lower_winner = opening_result lower in
  if not (unique [ upper.home_id; upper.away_id; lower.home_id; lower.away_id ])
  then Error "Play-in openings must feature four distinct teams"
  else
    match (upper_winner, lower_winner) with
    | Some upper_winner, Some away_id ->
        let home_id =
          if upper_winner = upper.home_id then upper.away_id else upper.home_id
        in
        Ok (Some { slot = snd (qualifying_slots conference); home_id; away_id })
    | _ -> Ok None

let bracket ~east ~west ~league_order ~winners =
  if
    List.length east <> 8
    || List.length west <> 8
    || (not (unique (east @ west)))
    || (not (unique league_order))
    || (not (List.for_all (fun id -> List.mem id league_order) (east @ west)))
    || not (unique (List.map fst winners))
  then
    Error
      "The bracket requires eight distinct seeds per conference and their \
       league ranks"
  else
    let league_rank = List.mapi (fun index id -> (id, index)) league_order in
    let collect conference teams =
      let slot suffix = prefix conference ^ suffix in
      let matchup round suffix higher_id lower_id =
        {
          slot = slot suffix;
          round;
          conference = Some conference;
          higher_id;
          lower_id;
        }
      in
      let seed number = List.nth teams (number - 1) in
      let first =
        let game ((higher, lower) as pair) =
          matchup First_round (pairing pair) (seed higher) (seed lower)
        in
        List.concat_map (fun (_, (a, b)) -> [ game a; game b ]) opening_pairs
      in
      let seed_rank = List.mapi (fun index id -> (id, index)) teams in
      let next round (suffix, (source_a, source_b)) =
        match
          ( List.assoc_opt (slot source_a) winners,
            List.assoc_opt (slot source_b) winners )
        with
        | Some a, Some b
          when List.mem_assoc a seed_rank && List.mem_assoc b seed_rank ->
            if List.assoc a seed_rank < List.assoc b seed_rank then
              Some (matchup round suffix a b)
            else Some (matchup round suffix b a)
        | _ -> None
      in
      let semifinals =
        List.filter_map (next Conference_semifinals) semifinal_feeders
      in
      let final =
        Option.to_list (next Conference_finals ("CF", conference_final_feeders))
      in
      first @ semifinals @ final
    in
    let finals =
      let east_final, west_final = finals_feeders in
      match
        (List.assoc_opt east_final winners, List.assoc_opt west_final winners)
      with
      | Some a, Some b when List.mem a east && List.mem b west ->
          let higher_id, lower_id =
            if List.assoc a league_rank < List.assoc b league_rank then (a, b)
            else (b, a)
          in
          [
            {
              slot = "FINALS";
              round = Finals;
              conference = None;
              higher_id;
              lower_id;
            };
          ]
      | _ -> []
    in
    let series = collect East east @ collect West west @ finals in
    if
      List.for_all
        (fun (slot, winner) ->
          List.exists
            (fun (series : series) ->
              series.slot = slot
              && (winner = series.higher_id || winner = series.lower_id))
            series)
        winners
    then
      Ok
        (List.stable_sort
           (fun (a : series) b -> compare a.round b.round)
           series)
    else
      Error "A bracket winner is outside its matchup or its series is not ready"

let higher_seed_hosts = function 1 | 2 | 5 | 7 -> true | _ -> false

let lottery_tickets (worst_first : lottery_team list) =
  let eligible =
    List.filter (fun team -> Option.is_none team.playoff_seed) worst_first
  in
  let exact_ranks count ranks =
    List.sort Int.compare ranks = List.init count (( + ) 1)
  in
  let valid_conference conference =
    let entries =
      List.filter (fun team -> team.conference = conference) worst_first
    in
    exact_ranks (Draft_rules.teams / 2)
      (List.map (fun team -> team.conference_seed) entries)
    && exact_ranks 8 (List.filter_map (fun team -> team.playoff_seed) entries)
  in
  let valid_seed (team : lottery_team) =
    match team.playoff_seed with
    | Some seed when seed <= 6 -> seed = team.conference_seed
    | Some 7 -> team.conference_seed = 7 || team.conference_seed = 8
    | Some 8 -> team.conference_seed >= 7 && team.conference_seed <= 10
    | None -> team.conference_seed >= 7
    | _ -> false
  in
  if
    (not
       (unique
          (List.map (fun (team : lottery_team) -> team.team_id) worst_first)))
    || (not
          (unique
             (List.map (fun (team : lottery_team) -> team.abbr) worst_first)))
    || (not (valid_conference East && valid_conference West))
    || not (List.for_all valid_seed worst_first)
  then
    Error
      "The lottery requires all 32 distinct teams with final conference and \
       playoff seeds"
  else
    let non_play_in =
      List.filter (fun team -> team.conference_seed > 10) eligible
    in
    let reduced_odds_team_ids =
      List.take 3 non_play_in
      |> List.map (fun (team : lottery_team) -> team.team_id)
    in
    Ok
      (List.map
         (fun (team : lottery_team) ->
           let weight =
             if team.conference_seed <= 8 then 1
             else if
               team.conference_seed <= 10
               || List.mem team.team_id reduced_odds_team_ids
             then 2
             else 3
           in
           (team, weight))
         eligible)

let first_slot year (team : lottery_team) =
  match (year, team.abbr) with 2027, "WAS" -> 2 | 2027, "UTA" -> 6 | _ -> 1

let weight_at year slot (team, weight) =
  if first_slot year team <= slot then weight else 0

let lottery ~year ~seed ~worst_first =
  let ( let* ) = Result.bind in
  let* tickets = lottery_tickets worst_first in
  let rng = Random_stream.create seed in
  let rec draw slot remaining =
    match remaining with
    | [] -> []
    | _ ->
        let weight = weight_at year slot in
        let pick =
          if slot > Draft_rules.weighted_slots then
            List.find (fun item -> weight item > 0) remaining
          else
            let total =
              List.fold_left (fun n item -> n + weight item) 0 remaining
            in
            let rec select index = function
              | [] -> assert false
              | item :: rest ->
                  if index < weight item then item
                  else select (index - weight item) rest
            in
            select (Random_stream.below rng total) remaining
        in
        let team, _ = pick in
        { team_id = team.team_id; slot; weight = weight_at year 1 pick }
        :: draw (slot + 1) (List.remove_assoc team remaining)
  in
  Ok (draw 1 tickets)
