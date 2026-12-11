open Domain

let pct (wins, losses) =
  match wins + losses with 0 -> (1, 2) | games -> (wins, games)

let compare_pct left right =
  let left_wins, left_games = pct left
  and right_wins, right_games = pct right in
  Int.compare (left_wins * right_games) (right_wins * left_games)

let record team =
  {
    team;
    rank = 0;
    wins = 0;
    losses = 0;
    conference_wins = 0;
    conference_losses = 0;
    home_wins = 0;
    home_losses = 0;
    away_wins = 0;
    away_losses = 0;
    point_differential = 0;
  }

let register record ~conference ~home margin =
  let win, loss = if margin > 0 then (1, 0) else (0, 1) in
  {
    record with
    wins = record.wins + win;
    losses = record.losses + loss;
    conference_wins = (record.conference_wins + if conference then win else 0);
    conference_losses =
      (record.conference_losses + if conference then loss else 0);
    home_wins = (record.home_wins + if home then win else 0);
    home_losses = (record.home_losses + if home then loss else 0);
    away_wins = (record.away_wins + if home then 0 else win);
    away_losses = (record.away_losses + if home then 0 else loss);
    point_differential = record.point_differential + margin;
  }

let compare_record a b = compare_pct (b.wins, b.losses) (a.wins, a.losses)

let rank_tied games teams =
  let records = Hashtbl.create (List.length teams) in
  List.iter (fun row -> Hashtbl.replace records row.team.id (0, 0)) teams;
  List.iter
    (fun (game : final_score) ->
      match
        ( Hashtbl.find_opt records game.home_id,
          Hashtbl.find_opt records game.away_id )
      with
      | Some (hw, hl), Some (aw, al) ->
          let home_won = game.home_points > game.away_points in
          Hashtbl.replace records game.home_id
            (if home_won then (hw + 1, hl) else (hw, hl + 1));
          Hashtbl.replace records game.away_id
            (if home_won then (aw, al + 1) else (aw + 1, al))
      | _ -> ())
    games;
  List.sort
    (fun a b ->
      let head_to_head =
        compare_pct
          (Hashtbl.find records b.team.id)
          (Hashtbl.find records a.team.id)
      in
      if head_to_head <> 0 then head_to_head
      else
        let conference =
          compare_pct
            (b.conference_wins, b.conference_losses)
            (a.conference_wins, a.conference_losses)
        in
        if conference <> 0 then conference
        else
          let margin =
            Int.compare
              (b.point_differential * max 1 (a.wins + a.losses))
              (a.point_differential * max 1 (b.wins + b.losses))
          in
          if margin <> 0 then margin else String.compare a.team.abbr b.team.abbr)
    teams

let standings ?conference teams games =
  let records = Hashtbl.create (List.length teams) in
  List.iter (fun team -> Hashtbl.add records team.id (record team)) teams;
  let games =
    List.filter
      (fun (game : final_score) ->
        match
          ( Hashtbl.find_opt records game.home_id,
            Hashtbl.find_opt records game.away_id )
        with
        | Some home, Some away
          when game.home_id <> game.away_id
               && game.home_points <> game.away_points ->
            let conference = home.team.conference = away.team.conference in
            let margin = game.home_points - game.away_points in
            Hashtbl.replace records game.home_id
              (register home ~conference ~home:true margin);
            Hashtbl.replace records game.away_id
              (register away ~conference ~home:false (-margin));
            true
        | _ -> false)
      games
  in
  let sorted =
    List.filter_map
      (fun (team : team) ->
        if Option.fold ~none:true ~some:(( = ) team.conference) conference then
          Hashtbl.find_opt records team.id
        else None)
      teams
    |> List.sort compare_record
  in
  let rec resolve = function
    | [] -> []
    | first :: rest ->
        let tied, rest =
          List.partition (fun row -> compare_record first row = 0) rest
        in
        (match tied with
          | [] -> [ first ]
          | _ -> rank_tied games (first :: tied))
        @ resolve rest
  in
  List.mapi (fun index row -> { row with rank = index + 1 }) (resolve sorted)

let prefix = function East -> "E-" | West -> "W-"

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
    Ok [ game "7-8" 7 8; game "9-10" 9 10 ]

let deciding_play_in conference games winners =
  let find suffix =
    let slot = prefix conference ^ suffix in
    ( List.find_opt (fun (game : postseason_game) -> game.slot = slot) games,
      List.assoc_opt slot winners )
  in
  match (find "7-8", find "9-10") with
  | (Some upper, Some upper_winner), (Some lower, Some lower_winner) ->
      if
        (upper_winner <> upper.home_id && upper_winner <> upper.away_id)
        || (lower_winner <> lower.home_id && lower_winner <> lower.away_id)
      then Error "Play-in winner is outside its matchup"
      else
        let home_id =
          if upper_winner = upper.home_id then upper.away_id else upper.home_id
        in
        Ok
          (Some
             {
               slot = prefix conference ^ "8-SEED";
               home_id;
               away_id = lower_winner;
             })
  | (Some _, _), (Some _, _) -> Ok None
  | _ -> Error "Both opening play-in matchups are required"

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
        [
          matchup First_round "1-8" (seed 1) (seed 8);
          matchup First_round "4-5" (seed 4) (seed 5);
          matchup First_round "2-7" (seed 2) (seed 7);
          matchup First_round "3-6" (seed 3) (seed 6);
        ]
      in
      let seed_rank = List.mapi (fun index id -> (id, index)) teams in
      let next round suffix source_a source_b =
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
        List.filter_map Fun.id
          [
            next Conference_semifinals "SF1" "1-8" "4-5";
            next Conference_semifinals "SF2" "2-7" "3-6";
          ]
      in
      let final = Option.to_list (next Conference_finals "CF" "SF1" "SF2") in
      first @ semifinals @ final
    in
    let finals =
      match (List.assoc_opt "E-CF" winners, List.assoc_opt "W-CF" winners) with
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

let lottery ~seed (teams : lottery_team list) =
  let eligible =
    List.filter (fun team -> Option.is_none team.playoff_seed) teams
  in
  let twice_each count values =
    List.sort Int.compare values
    = List.concat_map (fun rank -> [ rank; rank ]) (List.init count (( + ) 1))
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
    (not (unique (List.map (fun (team : lottery_team) -> team.team_id) teams)))
    || (not (twice_each 16 (List.map (fun team -> team.conference_seed) teams)))
    || (not
          (twice_each 8 (List.filter_map (fun team -> team.playoff_seed) teams)))
    || not (List.for_all valid_seed teams)
  then
    Error
      "The lottery requires all 32 distinct teams with final conference and \
       playoff seeds"
  else
    let non_play_in =
      List.filter (fun team -> team.conference_seed > 10) eligible
    in
    let relegated =
      take 3 non_play_in |> List.map (fun (team : lottery_team) -> team.team_id)
    in
    let tickets =
      List.map
        (fun (team : lottery_team) ->
          let weight =
            if team.conference_seed <= 8 then 1
            else if
              team.conference_seed <= 10 || List.mem team.team_id relegated
            then 2
            else 3
          in
          (team.team_id, weight))
        eligible
    in
    let rng = Random_stream.create seed in
    let rec select index = function
      | [] -> assert false
      | (id, weight) :: rest ->
          if index < weight then (id, weight) else select (index - weight) rest
    in
    let rec draw remaining = function
      | 0 -> ([], remaining)
      | count ->
          let total =
            List.fold_left (fun sum (_, weight) -> sum + weight) 0 remaining
          in
          let id, weight = select (Random_stream.below rng total) remaining in
          let drawn, remaining =
            draw (List.remove_assoc id remaining) (count - 1)
          in
          ((id, weight) :: drawn, remaining)
    in
    let drawn, remaining = draw tickets 4 in
    Ok
      (List.mapi
         (fun index (team_id, weight) -> { team_id; slot = index + 1; weight })
         (drawn @ remaining))
