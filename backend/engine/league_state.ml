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

let public_standings db season_id project =
  transaction db (fun () ->
      let* season = season db season_id in
      let* teams = teams db in
      let* scores = regular_finals db ~revealed_only:true season in
      ok (project teams scores))

let standings ?conference db ~season_id =
  public_standings db season_id (Rankings.standings ?conference)

let conference_standings db ~season_id conferences =
  public_standings db season_id (fun teams scores ->
      List.map
        (fun conference ->
          (conference, Rankings.standings ~conference teams scores))
        conferences)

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

let require_regular_schedule db (season : season) game_count =
  if game_count <> Schedule.game_count then
    conflict "The regular-season schedule is incomplete"
  else
    let* teams = teams db in
    let* matchups = collect db Q.regular_matchups season.id in
    let meetings = Hashtbl.create (List.length matchups) in
    let home_games = Hashtbl.create Schedule.team_count
    and away_games = Hashtbl.create Schedule.team_count in
    let count_for_key table key =
      Option.value (Hashtbl.find_opt table key) ~default:0
    in
    let add table key n =
      Hashtbl.replace table key (count_for_key table key + n)
    in
    List.iter
      (fun (home, away, games) ->
        add home_games home games;
        add away_games away games;
        add meetings (home, away) games)
      matchups;
    let valid_team (team : team) =
      count_for_key home_games team.id = Schedule.games_per_team / 2
      && count_for_key away_games team.id = Schedule.games_per_team / 2
      && List.for_all
           (fun (opponent : team) ->
             Schedule.valid_venues team opponent
               ~home:(count_for_key meetings (team.id, opponent.id))
               ~away:(count_for_key meetings (opponent.id, team.id)))
           teams
    in
    if List.length teams = Schedule.team_count && List.for_all valid_team teams
    then ok teams
    else
      conflict "The regular-season schedule has inconsistent matchups or venues"

let prepare_regular_season db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* count, last_day, _ = stage_bounds db season Regular_season in
      if count <> 0 then
        let* _ = require_regular_schedule db season count in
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
  let* teams = require_regular_schedule db season count in
  let* pending = find db Q.regular_pending season.id in
  if pending = 0 && season.regular_day >= last_day then ok (teams, last_day)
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

let play_in_openings teams scores =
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

let feeders_visible graph revealed slot =
  match List.assoc_opt slot graph with
  | None -> true
  | Some (left, right) -> revealed left && revealed right

let play_in_complete games =
  List.length games = Postseason.play_in_games
  && List.for_all (fun game -> Option.is_some (winner game)) games

let validate_play_in openings games =
  let winners = play_in_winners games in
  let decider conference =
    from_database (Postseason.deciding_play_in conference openings winners)
  in
  let* east = decider East in
  let* west = decider West in
  let expected = openings @ Option.to_list east @ Option.to_list west in
  let revealed slot =
    List.exists (fun (g : game) -> g.slot = Some slot && g.revealed) games
  in
  let dated game =
    match game.slot with
    | Some slot ->
        Postseason.play_in_day slot = game.day
        && ((not game.revealed)
           || feeders_visible Postseason.play_in_feeders revealed slot)
    | None -> false
  in
  if
    List.length games = List.length expected
    && List.sort compare (play_in_matches games) = List.sort compare expected
    && List.for_all dated games
  then ok ()
  else
    conflict "The existing play-in bracket has missing or inconsistent matchups"

let validate_conference_seeds stored standings =
  let expected =
    List.map (fun (row : standing) -> (row.team.id, Some row.rank)) standings
    |> List.sort compare
  in
  let actual =
    List.map (fun (id, rank, _) -> (id, rank)) stored |> List.sort compare
  in
  if actual = expected then ok ()
  else conflict "Stored conference seeds disagree with the final standings"

type postseason_state = {
  regular_length : int;
  league : standing list;
  standings : standing list;
  stored : (int * int option * int option) list;
  play_in : game list;
}

let load_postseason db season ~initialize =
  let* teams, regular_length = require_regular_complete db season in
  let* scores = regular_finals db season in
  let* standings, openings = play_in_openings teams scores in
  let* play_in = games db season Play_in in
  let* stored = collect db Q.seeds season.id in
  let* () =
    if initialize && play_in = [] then ok ()
    else
      let* () = validate_conference_seeds stored standings in
      validate_play_in openings play_in
  in
  let league = Rankings.standings teams scores in
  ok ({ regular_length; league; standings; stored; play_in }, openings)

let prepare_play_in db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* state, openings = load_postseason db season ~initialize:true in
      if state.play_in <> [] then ok ()
      else
        let standings = state.standings in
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

let qualification state ~initialize =
  if not (play_in_complete state.play_in) then
    conflict "Finish all play-in games before opening the playoffs"
  else
    let winners = play_in_winners state.play_in in
    let conference_seeds conference =
      let seventh, eighth = Postseason.qualifying_slots conference in
      let direct =
        List.filter_map
          (fun (row : standing) ->
            if row.team.conference = conference && row.rank <= 6 then
              Some row.team.id
            else None)
          state.standings
      in
      direct @ [ List.assoc seventh winners; List.assoc eighth winners ]
    in
    let east = conference_seeds East and west = conference_seeds West in
    let ranked = List.mapi (fun i id -> (id, i + 1)) in
    let assignments = ranked east @ ranked west in
    let matches (id, _, seed) = seed = List.assoc_opt id assignments in
    if
      (initialize && List.for_all (fun (_, _, seed) -> seed = None) state.stored)
      || List.for_all matches state.stored
    then
      let league_order = List.map (fun row -> row.team.id) state.league in
      let bracket ~winners =
        from_database (Postseason.bracket ~east ~west ~league_order ~winners)
      in
      ok (assignments, bracket)
    else conflict "Playoff seeds disagree with the standings or play-in winners"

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

let validate_playoffs bracket series playoff_games =
  let* possible = bracket ~winners:(series_winners series) in
  let rounds = List.map fst Postseason.round_series in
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
  let rec opening_day day = function
    | [] -> []
    | round :: later ->
        let last_day =
          List.fold_left
            (fun latest row ->
              if row.series.round <> round then latest
              else
                List.fold_left
                  (fun latest (game : game) -> max latest game.day)
                  latest (ordered_games row.row_id))
            day series
        in
        (round, day) :: opening_day (last_day + Postseason.series_spacing) later
  in
  let starts = opening_day 1 rounds in
  let revealed slot =
    List.exists (fun row -> row.series.slot = slot && row.revealed) series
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
          && game.day = previous_day + Postseason.series_spacing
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
    && row.revealed
       = (Option.is_some row.winner
         && List.for_all (fun (game : game) -> game.revealed) games)
    && ((not (List.exists (fun (game : game) -> game.revealed) games))
       || feeders_visible Postseason.playoff_feeders revealed row.series.slot)
    && validate 1
         (List.assoc row.series.round starts - Postseason.series_spacing)
         0 0 false games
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
      let* state, _ = load_postseason db season ~initialize:false in
      let initialize = existing = [] && playoff_games = [] in
      let* assignments, bracket = qualification state ~initialize in
      if not initialize then validate_playoffs bracket existing playoff_games
      else
        let* () =
          iter
            (fun (id, rank) -> exec db Q.playoff_seed (rank, season_id, id))
            assignments
        in
        let* matchups = bracket ~winners:[] in
        iter (open_series db season ~day:1) matchups)

let round_won series round =
  List.for_all
    (fun row -> row.series.round <> round || Option.is_some row.winner)
    series

let advance_playoffs db (season : season) bracket (game : game) =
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
          let* matchups = bracket ~winners:(series_winners series) in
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
