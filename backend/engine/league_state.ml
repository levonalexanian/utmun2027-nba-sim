open Domain
open Domain.Standings_types
open Domain.Postseason_types
open Store

module Seed = struct
  type t = {
    team_id : int;
    conference_seed : int option;
    playoff_seed : int option;
  }
end

module Bracket = struct
  type entry = {
    id : int;
    matchup : series;
    winner_team_id : int option;
    revealed : bool;
  }

  type game = {
    id : int;
    day : int;
    home_id : int;
    away_id : int;
    play_in_slot : string option;
    series_id : int option;
    series_game_number : int option;
    score : (int * int) option;
    revealed : bool;
  }

  type t = { series : entry list; games : game list }
end

let standings ?conference db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* teams = teams db in
      let* scores = regular_finals db ~revealed_only:true season in
      ok (Rankings.standings ?conference teams scores))

let conference_standings db ~season_id conferences =
  transaction db (fun () ->
      let* season = season db season_id in
      let* teams = teams db in
      let* scores = regular_finals db ~revealed_only:true season in
      ok
        (List.map
           (fun conference ->
             (conference, Rankings.standings ~conference teams scores))
           conferences))

let seeds db ~season_id =
  let* _ = season db season_id in
  let* rows = collect db Q.seeds season_id in
  ok
    (List.map
       (fun (team_id, conference_seed, playoff_seed) ->
         ({ team_id; conference_seed; playoff_seed } : Seed.t))
       rows)

let game_seed (season : season) key =
  Random_stream.derive ~start_year:season.year ~season_seed:season.seed key

let require_regular_schedule db (season : season) count =
  if count <> Schedule.game_count then
    conflict "The regular-season schedule is incomplete"
  else
    let* teams = teams db in
    let* matchups = collect db Q.regular_matchups season.id in
    let meetings = Hashtbl.create (List.length matchups) in
    let home_games = Hashtbl.create Schedule.team_count
    and away_games = Hashtbl.create Schedule.team_count in
    let count table key =
      Option.value (Hashtbl.find_opt table key) ~default:0
    in
    let add table key n = Hashtbl.replace table key (count table key + n) in
    List.iter
      (fun (home, away, games) ->
        add home_games home games;
        add away_games away games;
        add meetings (home, away) games)
      matchups;
    let valid_team (team : team) =
      count home_games team.id = Schedule.games_per_team / 2
      && count away_games team.id = Schedule.games_per_team / 2
      && List.for_all
           (fun (opponent : team) ->
             Schedule.valid_venues team opponent
               ~home:(count meetings (team.id, opponent.id))
               ~away:(count meetings (opponent.id, team.id)))
           teams
    in
    if List.length teams = Schedule.team_count && List.for_all valid_team teams
    then ok ()
    else
      conflict "The regular-season schedule has inconsistent matchups or venues"

let prepare_regular_season db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* count, last_day, _ = stage_bounds db season Regular_season in
      if count <> 0 then
        let* () = require_regular_schedule db season count in
        ok last_day
      else
        let* teams = teams db in
        let* schedule =
          pure
            (Schedule.schedule ~start_year:season.year ~season_seed:season.seed
               teams)
        in
        let* () =
          iter
            (fun (game : scheduled_game) ->
              insert_game db season Regular_season ~day:game.day
                ~home:game.home.id ~away:game.away.id ~seed:game.seed ())
            schedule
        in
        ok
          (List.fold_left
             (fun last (game : scheduled_game) -> max last game.day)
             0 schedule))

let require_regular_complete db (season : season) =
  let* count, last_day, _ = stage_bounds db season Regular_season in
  let* () = require_regular_schedule db season count in
  let* pending = find db Q.regular_pending season.id in
  if pending = 0 && season.regular_day >= last_day then ok ()
  else conflict "Finish the regular season before the play-in"

let insert_play_in db season ~day (game : postseason_game) =
  let seed = game_seed season (Play_in_game game.slot) in
  insert_game db season Play_in ~day ~home:game.home_id ~away:game.away_id ~seed
    ~slot:game.slot ()

let play_in_matches games =
  List.filter_map
    (fun (game : game) ->
      Option.map
        (fun slot ->
          ({ slot; home_id = game.home; away_id = game.away } : postseason_game))
        game.slot)
    games

let play_in_winners games =
  List.filter_map
    (fun (game : game) ->
      match (game.slot, winner game) with
      | Some slot, Some id -> Some (slot, id)
      | _ -> None)
    games

let from_database = function
  | Ok value -> ok value
  | Error reason -> conflict reason

let play_in_openings db season =
  let* teams = teams db in
  let* scores = regular_finals db season in
  let east = Rankings.standings ~conference:East teams scores
  and west = Rankings.standings ~conference:West teams scores in
  let opening conference rows =
    from_database
      (Postseason.opening_play_in conference
         (List.map (fun row -> row.team.id) rows))
  in
  let* first_east = opening East east in
  let* first_west = opening West west in
  ok (east @ west, first_east @ first_west)

let validate_play_in openings games =
  let winners = play_in_winners games in
  let decider conference =
    from_database (Postseason.deciding_play_in conference openings winners)
  in
  let* east = decider East in
  let* west = decider West in
  let expected = openings @ Option.to_list east @ Option.to_list west in
  let dated game =
    match game.slot with
    | Some slot -> Postseason.play_in_day slot = game.day
    | None -> false
  in
  if
    List.length games = List.length expected
    && List.sort compare (play_in_matches games) = List.sort compare expected
    && List.for_all dated games
  then ok ()
  else
    conflict "The existing play-in bracket has missing or inconsistent matchups"

let validate_conference_seeds db (season : season) standings =
  let* stored = collect db Q.seeds season.id in
  let expected =
    List.map (fun (row : standing) -> (row.team.id, Some row.rank)) standings
    |> List.sort compare
  in
  let actual =
    List.map (fun (id, rank, _) -> (id, rank)) stored |> List.sort compare
  in
  if actual = expected then ok ()
  else conflict "Stored conference seeds disagree with the final standings"

let prepare_play_in db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* () = require_regular_complete db season in
      let* games = games db season Play_in in
      let* standings, openings = play_in_openings db season in
      if games <> [] then
        let* () = validate_conference_seeds db season standings in
        validate_play_in openings games
      else
        let* () =
          iter
            (fun row ->
              exec db Q.conference_seed (season.id, row.team.id, row.rank))
            standings
        in
        iter
          (fun (game : postseason_game) ->
            insert_play_in db season
              ~day:(Postseason.play_in_day game.slot)
              game)
          openings)

let advance_play_in db season =
  let* games = games db season Play_in in
  let matches = play_in_matches games and winners = play_in_winners games in
  let maybe_insert conference =
    let* result =
      from_database (Postseason.deciding_play_in conference matches winners)
    in
    match result with
    | Some (next : postseason_game)
      when not
             (List.exists
                (fun (game : postseason_game) -> game.slot = next.slot)
                matches) ->
        insert_play_in db season ~day:(Postseason.play_in_day next.slot) next
    | _ -> ok ()
  in
  let* () = maybe_insert East in
  maybe_insert West

let playoff_seeds conference teams seeds =
  List.filter_map
    (fun (team : team) ->
      if team.conference <> conference then None
      else
        List.find_map
          (fun (id, _, playoff) ->
            if team.id = id then Option.map (fun seed -> (seed, id)) playoff
            else None)
          seeds)
    teams
  |> List.sort compare
  |> fun ranks ->
  if List.map fst ranks = List.init 8 (( + ) 1) then ok (List.map snd ranks)
  else
    conflict
      "Playoff seeds must contain ranks 1 to 8 exactly once in each conference"

let next_bracket db season ~winners =
  let* teams = teams db in
  let* scores = regular_finals db season in
  let* seeds = collect db Q.seeds (season : season).id in
  let* east = playoff_seeds East teams seeds in
  let* west = playoff_seeds West teams seeds in
  let league_order =
    Rankings.standings teams scores |> List.map (fun row -> row.team.id)
  in
  from_database (Postseason.bracket ~east ~west ~league_order ~winners)

let bracket_entries series =
  List.map
    (fun row ->
      ({
         id = row.row_id;
         matchup = row.series;
         winner_team_id = row.winner;
         revealed = row.revealed;
       }
        : Bracket.entry))
    series

let bracket_series db ~season_id =
  let* season = season db season_id in
  let* series = list_series db season in
  ok (bracket_entries series)

let bracket db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* series = list_series db season in
      let* play_in = games db season Play_in in
      let* playoffs = games db season Playoffs in
      let series = bracket_entries series in
      let games =
        List.map
          (fun (game : game) ->
            ({
               id = game.id;
               day = game.day;
               home_id = game.home;
               away_id = game.away;
               play_in_slot = game.slot;
               series_id = game.series_id;
               series_game_number = game.number;
               score =
                 (match (game.home_score, game.away_score) with
                 | Some home, Some away -> Some (home, away)
                 | _ -> None);
               revealed = game.revealed;
             }
              : Bracket.game))
          (play_in @ playoffs)
      in
      ok ({ series; games } : Bracket.t))

let series_venues (series : series) number =
  if Postseason.higher_seed_hosts number then (series.higher_id, series.lower_id)
  else (series.lower_id, series.higher_id)

let schedule_series_game db season ~day ~series_id ~number (series : series) =
  let home, away = series_venues series number in
  let seed = game_seed season (Playoff_game { slot = series.slot; number }) in
  insert_game db season Playoffs ~day ~home ~away ~seed
    ~series:(series_id, number) ()

let open_series db (season : season) ~day (series : series) =
  let* series_id =
    find db Q.insert_series
      ( season.id,
        round_sql series.round,
        Option.map conference_sql series.conference,
        series.slot,
        series.higher_id,
        series.lower_id )
  in
  schedule_series_game db season ~day ~series_id ~number:1 series

let series_winners rows =
  List.filter_map
    (fun row -> Option.map (fun id -> (row.series.slot, id)) row.winner)
    rows

let validate_playoffs db season series playoff_games =
  let* possible = next_bracket db season ~winners:(series_winners series) in
  let rounds =
    [ First_round; Conference_semifinals; Conference_finals; Finals ]
  in
  let rec required = function
    | [] -> []
    | round :: later ->
        let matchups =
          List.filter (fun (matchup : series) -> matchup.round = round) possible
        in
        let finished matchup =
          List.exists
            (fun row -> row.series = matchup && Option.is_some row.winner)
            series
        in
        if matchups <> [] && List.for_all finished matchups then
          matchups @ required later
        else matchups
  in
  let ordered_games id =
    List.filter (fun game -> game.series_id = Some id) playoff_games
    |> List.sort (fun a b -> compare a.number b.number)
  in
  let valid_series row =
    let rec validate number previous_day higher lower hidden = function
      | [] ->
          if higher = Postseason.wins_to_clinch then
            row.winner = Some row.series.higher_id
          else if lower = Postseason.wins_to_clinch then
            row.winner = Some row.series.lower_id
          else false
      | game :: rest -> (
          number <= Postseason.series_games
          && game.number = Some number
          && (number = 1 || game.day = previous_day + Postseason.series_spacing)
          && series_venues row.series number = (game.home, game.away)
          && ((not game.revealed) || not hidden)
          && max higher lower < Postseason.wins_to_clinch
          &&
          match (game.home_score, game.away_score) with
          | None, None -> rest = [] && (not game.revealed) && row.winner = None
          | Some home, Some away when home <> away ->
              let winner =
                winner_of_score ~home:game.home ~away:game.away home away
              in
              validate (number + 1) game.day
                (higher + Bool.to_int (winner = row.series.higher_id))
                (lower + Bool.to_int (winner = row.series.lower_id))
                (hidden || not game.revealed)
                rest
          | _ -> false)
    in
    let games = ordered_games row.row_id in
    games <> []
    && ((not row.revealed)
       || Option.is_some row.winner
          && List.for_all (fun (game : game) -> game.revealed) games)
    && validate 1 0 0 0 false games
  in
  if
    List.sort compare (List.map (fun row -> row.series) series)
    = List.sort compare (required rounds)
    && List.for_all valid_series series
    && List.for_all
         (fun game ->
           List.exists (fun row -> game.series_id = Some row.row_id) series)
         playoff_games
  then ok ()
  else
    conflict
      "The existing playoff bracket has missing or inconsistent series or games"

let prepare_playoffs db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* existing = list_series db season in
      let* playoff_games = games db season Playoffs in
      let* play_in = games db season Play_in in
      let* standings, openings = play_in_openings db season in
      let* () = validate_conference_seeds db season standings in
      let* () = validate_play_in openings play_in in
      if
        List.length play_in <> Postseason.play_in_games
        || List.exists (fun game -> Option.is_none (winner game)) play_in
      then conflict "Finish all play-in games before opening the playoffs"
      else if existing <> [] || playoff_games <> [] then
        validate_playoffs db season existing playoff_games
      else
        let* teams = teams db in
        let* seeds = collect db Q.seeds season_id in
        let winners = play_in_winners play_in in
        let seed_conference conference =
          let prefix = Postseason.prefix conference in
          match
            ( List.assoc_opt (prefix ^ "7-8") winners,
              List.assoc_opt (prefix ^ "8-SEED") winners )
          with
          | Some seven, Some eight ->
              let direct =
                List.filter_map
                  (fun (id, seed, _) ->
                    match seed with
                    | Some seed
                      when seed <= 6
                           && List.exists
                                (fun (team : team) ->
                                  team.id = id && team.conference = conference)
                                teams ->
                        Some (seed, id)
                    | _ -> None)
                  seeds
              in
              if
                List.sort Int.compare (List.map fst direct)
                <> [ 1; 2; 3; 4; 5; 6 ]
              then conflict "The conference standings have not been seeded"
              else
                iter
                  (fun (rank, id) ->
                    exec db Q.playoff_seed (rank, season_id, id))
                  (direct @ [ (7, seven); (8, eight) ])
          | _ -> conflict "Finish all play-in games before opening the playoffs"
        in
        let* () = seed_conference East in
        let* () = seed_conference West in
        let* matchups = next_bracket db season ~winners:[] in
        iter (open_series db season ~day:1) matchups)

let round_won series round =
  List.for_all
    (fun row -> row.series.round <> round || Option.is_some row.winner)
    series

let advance_playoffs db (season : season) (game : game) =
  let* series = list_series db season in
  match
    ( List.find_opt (fun row -> Some row.row_id = game.series_id) series,
      game.number )
  with
  | Some current, Some number ->
      let* finals = collect db Q.series_finals current.row_id in
      let higher, lower =
        List.fold_left
          (fun (higher, lower) (home, away, home_points, away_points) ->
            let winner = winner_of_score ~home ~away home_points away_points in
            if winner = current.series.higher_id then (higher + 1, lower)
            else if winner = current.series.lower_id then (higher, lower + 1)
            else failwith "A playoff game winner is outside its series")
          (0, 0) finals
      in
      if max higher lower < Postseason.wins_to_clinch then
        schedule_series_game db season
          ~day:(game.day + Postseason.series_spacing)
          ~series_id:current.row_id ~number:(number + 1) current.series
      else
        let champion =
          if higher = Postseason.wins_to_clinch then current.series.higher_id
          else current.series.lower_id
        in
        let* () = exec db Q.win_series (champion, current.row_id) in
        let series =
          List.map
            (fun row ->
              if row.row_id = current.row_id then
                { row with winner = Some champion }
              else row)
            series
        in
        if
          (not (round_won series current.series.round))
          || current.series.round = Finals
        then ok ()
        else
          let* matchups =
            next_bracket db season ~winners:(series_winners series)
          in
          let next =
            List.filter
              (fun (matchup : series) ->
                not
                  (List.exists
                     (fun row -> row.series.slot = matchup.slot)
                     series))
              matchups
          in
          let* _, last_day, _ = stage_bounds db season Playoffs in
          iter
            (open_series db season ~day:(last_day + Postseason.series_spacing))
            next
  | _ -> conflict "Playoff game is missing its series or game number"
