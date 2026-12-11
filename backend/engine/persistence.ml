open Domain
open Domain.Game_types
open Domain.Standings_types
open Domain.Postseason_types
open Domain.Lottery_types
open Store

type connection = Store.connection

type error = Store.error =
  | Invalid of string
  | Conflict of string
  | Database of Caqti_error.t

exception Transaction_cleanup_failed = Store.Transaction_cleanup_failed

let error_message = Store.error_message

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
        add meetings (min home away, max home away) games)
      matchups;
    let valid_team (team : team) =
      count home_games team.id = Schedule.games_per_team / 2
      && count away_games team.id = Schedule.games_per_team / 2
      && List.for_all
           (fun (opponent : team) ->
             let games =
               count meetings (min team.id opponent.id, max team.id opponent.id)
             in
             if team.id = opponent.id then games = 0
             else if team.conference <> opponent.conference then games = 2
             else if team.division = opponent.division then games = 4
             else games = 3 || games = 4)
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
  if
    List.length games = List.length expected
    && List.sort compare (play_in_matches games) = List.sort compare expected
  then ok ()
  else
    conflict "The existing play-in bracket has missing or inconsistent matchups"

let prepare_play_in db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* () = require_regular_complete db season in
      let* games = games db season Play_in in
      let* standings, openings = play_in_openings db season in
      if games <> [] then validate_play_in openings games
      else
        let* () =
          iter
            (fun row ->
              exec db Q.conference_seed (season.id, row.team.id, row.rank))
            standings
        in
        iter (insert_play_in db season ~day:1) openings)

let advance_play_in db season game =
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
        insert_play_in db season ~day:(game.day + 2) next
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

let bracket db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      let* series = list_series db season in
      let* play_in = games db season Play_in in
      let* playoffs = games db season Playoffs in
      let series =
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
      in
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
  let* expected = next_bracket db season ~winners:(series_winners series) in
  let first_round matchups =
    List.filter (fun (series : series) -> series.round = First_round) matchups
  in
  let existing = List.map (fun row -> row.series) series in
  let valid_game (game : game) =
    match (game.series_id, game.number) with
    | Some id, Some number when number >= 1 && number <= 7 ->
        List.exists
          (fun row ->
            row.row_id = id
            && series_venues row.series number = (game.home, game.away))
          series
    | _ -> false
  in
  let has_opener row =
    List.exists
      (fun game -> game.series_id = Some row.row_id && game.number = Some 1)
      playoff_games
  in
  if
    List.sort compare (first_round existing)
    = List.sort compare (first_round expected)
    && List.for_all (fun matchup -> List.mem matchup expected) existing
    && List.for_all has_opener series
    && List.for_all valid_game playoff_games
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
      let* _, openings = play_in_openings db season in
      let* () = validate_play_in openings play_in in
      if
        List.length play_in <> 6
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
      if max higher lower < 4 then
        schedule_series_game db season ~day:(game.day + 2)
          ~series_id:current.row_id ~number:(number + 1) current.series
      else
        let champion =
          if higher = 4 then current.series.higher_id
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
          iter (open_series db season ~day:(last_day + 2)) next
  | _ -> conflict "Playoff game is missing its series or game number"

let lottery_pool db year =
  let* previous = find_opt db Q.previous_season (year - 1) in
  match previous with
  | Some previous_id ->
      let* prior = Store.season db previous_id in
      let* () =
        if prior.phase = Phase.Complete then ok ()
        else conflict "The prior season must be complete before the lottery"
      in
      let* teams = teams db in
      let* scores = regular_finals db prior in
      let* seeds = collect db Q.seeds previous_id in
      let entries =
        Rankings.standings teams scores
        |> List.rev
        |> List.filter_map (fun row ->
            List.find_map
              (fun (id, conference_seed, playoff_seed) ->
                if id <> row.team.id then None
                else
                  Option.map
                    (fun conference_seed ->
                      ({
                         team_id = id;
                         conference = row.team.conference;
                         conference_seed;
                         playoff_seed;
                       }
                        : lottery_team))
                    conference_seed)
              seeds)
      in
      if List.length entries <> Schedule.team_count then
        conflict "The prior season is missing its postseason seeds"
      else ok (teams, entries)
  | None -> conflict "The prior season must be complete before the lottery"

let preview_lottery db ~year =
  let* teams, entries = lottery_pool db year in
  match Postseason.lottery_tickets entries with
  | Error reason -> conflict reason
  | Ok tickets ->
      let abbreviations =
        List.map (fun (team : team) -> (team.id, team.abbr)) teams
      in
      ok
        (List.map
           (fun (id, weight) -> (List.assoc id abbreviations, weight))
           tickets)

let run_lottery db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      if season.year <= 2026 then
        conflict
          "Use the published order and League Office assignments for the 2026 \
           opening draft"
      else
        let* stored = collect db Q.lottery season_id in
        let picks =
          List.filter_map
            (fun (team_id, slot, count) ->
              match count with
              | Some weight when weight >= 1 && weight <= 3 ->
                  Some ({ team_id; slot; weight } : lottery_pick)
              | _ -> None)
            stored
        in
        let complete =
          List.map (fun (pick : lottery_pick) -> pick.slot) picks
          = List.init 16 (( + ) 1)
          && List.length stored = List.length picks
        in
        if complete && Option.is_some season.lottery_seed then ok picks
        else if stored <> [] || Option.is_some season.lottery_seed then
          conflict "The stored draft lottery is incomplete"
        else
          let* _, entries = lottery_pool db season.year in
          let seed = game_seed season Lottery in
          let* picks =
            match Postseason.lottery ~seed entries with
            | Ok picks -> ok picks
            | Error reason -> conflict reason
          in
          let* () =
            iter
              (fun (pick : lottery_pick) ->
                exec db Q.update_lottery
                  (season_id, pick.team_id, pick.slot, pick.weight))
              picks
          in
          let* () = exec db Q.mark_lottery (seed, season_id) in
          ok picks)

type command =
  | Days of int
  | Through_date of string
  | To_trade_deadline
  | To_regular_season_end
  | Next_game
  | Finish_series of int
  | Finish_round
  | Finish_playoffs

type completion = {
  stage_completed : bool;
  completed_series_ids : int list;
  completed_rounds : round list;
  season_completed : bool;
  champion_team_id : int option;
}

type run = {
  transaction_id : int;
  stage : stage;
  completion : completion option;
  game_ids : int list;
  injuries : int;
  from_day : int;
  through_day : int;
  cancelled : bool;
}

type progress = {
  games : int list;
  teams : int list;
  injuries : int;
  checkpoint : int;
  game_days : (int * int) option;
  cancelled : bool;
}

let init checkpoint =
  {
    games = [];
    teams = [];
    injuries = 0;
    checkpoint;
    game_days = None;
    cancelled = false;
  }

let add_result ~day progress (game : game) (result : game_result) =
  {
    progress with
    games = game.id :: progress.games;
    teams = game.home :: game.away :: progress.teams;
    injuries = progress.injuries + List.length result.injuries;
    checkpoint = max day progress.checkpoint;
    game_days =
      Some
        (match progress.game_days with
        | None -> (day, day)
        | Some (first, last) -> (min first day, max last day));
  }

let rec fold_games f progress = function
  | [] -> ok progress
  | game :: rest ->
      let* progress = f progress game in
      fold_games f progress rest

let yield () = Lwt.map (fun () -> Ok ()) (Lwt.pause ())

let regular_target (season : season) last_day = function
  | Days count when count > 0 ->
      Ok (season.regular_day + min count (max 0 (last_day - season.regular_day)))
  | Through_date date -> (
      match Schedule.day_of_date ~start_year:season.year date with
      | Some day -> Ok (min day last_day)
      | None ->
          Error
            "Use a valid YYYY-MM-DD date on or after the regular-season start")
  | To_trade_deadline | To_regular_season_end -> Ok last_day
  | _ -> Error "Choose a valid regular-season simulation command"

let regular db (season : season) ~calibration ~length ~cancelled ~target =
  let rec play_day progress day =
    if day > target then ok progress
    else
      let* () = yield () in
      if cancelled () then ok { progress with cancelled = true }
      else
        let* games = pending_regular_day db season day in
        let play progress game =
          let* result =
            simulate db season Regular_season ~calibration
              ~regular_length:length ~play_in_length:0 game
          in
          ok (add_result ~day progress game result)
        in
        let* progress = fold_games play progress games in
        let* () =
          exec db Q.advance_regular
            (day, season.deadline || day = length, season.id)
        in
        play_day { progress with checkpoint = day } (day + 1)
  in
  play_day (init season.regular_day) (season.regular_day + 1)

let active_round series =
  List.find_map
    (fun row ->
      if Option.is_none row.winner then Some row.series.round else None)
    series

let filter_pending stage series command pending =
  match command with
  | Next_game -> Ok pending
  | Finish_playoffs when stage = Playoffs -> Ok pending
  | Finish_series id when stage = Playoffs ->
      if List.exists (fun row -> row.row_id = id) series then
        Ok (List.filter (fun game -> game.series_id = Some id) pending)
      else Error "Unknown playoff series"
  | Finish_round when stage = Play_in -> Ok pending
  | Finish_round ->
      let round = active_round series in
      let ids =
        List.filter_map
          (fun row ->
            if Some row.series.round = round then Some row.row_id else None)
          series
      in
      Ok
        (List.filter
           (fun game ->
             Option.fold ~none:false
               ~some:(fun id -> List.mem id ids)
               game.series_id)
           pending)
  | _ -> Error "Choose a valid postseason simulation command"

let pending_postseason stage series command games =
  let pending = List.filter (fun game -> Option.is_none (winner game)) games in
  pure (filter_pending stage series command pending)

let postseason db season stage ~calibration ~regular_length ~play_in_length
    ~checkpoint ~initial_round ~cancelled command pending =
  let offset =
    regular_length + if stage = Playoffs then play_in_length else 0
  in
  let rec play_day progress = function
    | [] -> ok progress
    | first :: _ as pending ->
        let* () = yield () in
        if cancelled () then ok { progress with cancelled = true }
        else
          let play progress (game : game) =
            let* result =
              simulate db season stage ~calibration ~regular_length
                ~play_in_length game
            in
            let* () =
              if stage = Play_in then advance_play_in db season game
              else advance_playoffs db season game
            in
            ok (add_result ~day:(offset + game.day) progress game result)
          in
          if command = Next_game then play progress first
          else
            let* progress =
              fold_games play progress
                (List.filter
                   (fun (game : game) -> game.day = first.day)
                   pending)
            in
            let* series =
              if stage = Playoffs then list_series db season else ok []
            in
            if
              command = Finish_round && stage = Playoffs
              && active_round series <> initial_round
            then ok progress
            else
              let* games = games db season stage in
              let* pending = pending_postseason stage series command games in
              play_day progress pending
  in
  play_day (init checkpoint) pending

let command_name = function
  | Days count -> Printf.sprintf "days:%d" count
  | Through_date date -> "through-date:" ^ date
  | To_trade_deadline -> "to-trade-deadline"
  | To_regular_season_end -> "to-regular-season-end"
  | Next_game -> "next-game"
  | Finish_series series -> Printf.sprintf "finish-series:%d" series
  | Finish_round -> "finish-round"
  | Finish_playoffs -> "finish-playoffs"

let completion_json completion =
  `Assoc
    [
      ("stageCompleted", `Bool completion.stage_completed);
      ( "completedSeriesIds",
        `List (List.map (fun id -> `Int id) completion.completed_series_ids) );
      ( "completedRounds",
        `List
          (List.map
             (fun round -> `String (round_sql round))
             completion.completed_rounds) );
      ("seasonCompleted", `Bool completion.season_completed);
      ( "championTeamId",
        Option.fold ~none:`Null
          ~some:(fun id -> `Int id)
          completion.champion_team_id );
    ]

let completion_of_json json =
  let open Yojson.Safe.Util in
  match json with
  | `Null -> None
  | record ->
      Some
        {
          stage_completed = member "stageCompleted" record |> to_bool;
          completed_series_ids =
            member "completedSeriesIds" record |> to_list |> List.map to_int;
          completed_rounds =
            member "completedRounds" record
            |> to_list
            |> List.map (fun value -> round_of_sql (to_string value));
          season_completed = member "seasonCompleted" record |> to_bool;
          champion_team_id = member "championTeamId" record |> to_option to_int;
        }

let remember db (season : season) ~snapshot_file ~actor_note ~command ~stage
    ~completion ~checkpoint progress =
  let* ending = Store.season db season.id in
  let game_ids = List.rev progress.games in
  let from_day, through_day =
    match progress.game_days with
    | Some range -> range
    | None when not progress.cancelled -> (checkpoint + 1, progress.checkpoint)
    | None -> (checkpoint, progress.checkpoint)
  in
  let before =
    `Assoc
      [
        ("phase", `String (Phase.to_string season.phase));
        ("day", `Int checkpoint);
        ("command", `String (command_name command));
        ("tradeDeadlinePassed", `Bool season.deadline);
      ]
  in
  let after =
    `Assoc
      [
        ("phase", `String (Phase.to_string ending.phase));
        ("day", `Int progress.checkpoint);
        ("fromDay", `Int from_day);
        ("throughDay", `Int through_day);
        ("tradeDeadlinePassed", `Bool ending.deadline);
        ("games", `List (List.map (fun id -> `Int id) game_ids));
        ("injuries", `Int progress.injuries);
        ("cancelled", `Bool progress.cancelled);
        ("completion", completion_json completion);
      ]
  in
  let notes =
    match progress.game_days with
    | Some (first, last) ->
        let count = List.length game_ids in
        let noun = if count = 1 then "game" else "games" in
        if first = last then
          Printf.sprintf "Simulated %d %s on day %d" count noun first
        else
          Printf.sprintf "Simulated %d %s from day %d through day %d" count noun
            first last
    | None when progress.cancelled && progress.checkpoint = checkpoint ->
        "Cancelled simulation before any games"
    | None ->
        let action =
          if progress.cancelled then "Cancelled simulation after advancing"
          else "Advanced"
        in
        Printf.sprintf "%s to day %d with no scheduled games" action through_day
  in
  let* transaction_id =
    find db Q.audit
      ( season.id,
        notes,
        Yojson.Safe.to_string before,
        Yojson.Safe.to_string after,
        through_day,
        actor_note,
        snapshot_file )
  in
  let* () =
    iter
      (fun id -> exec db Q.audit_team (transaction_id, id))
      (List.sort_uniq Int.compare progress.teams)
  in
  ok
    {
      transaction_id;
      stage;
      completion = Some completion;
      game_ids;
      injuries = progress.injuries;
      from_day;
      through_day;
      cancelled = progress.cancelled;
    }

let replay transaction_id command before after =
  let open Yojson.Safe.Util in
  match (before, after) with
  | Some before, Some after -> (
      try
        let before = Yojson.Safe.from_string before
        and after = Yojson.Safe.from_string after in
        if member "command" before |> to_string <> command_name command then
          conflict
            "The snapshot key was already used for a different simulation \
             command"
        else
          let phase = member "phase" before |> to_string |> Phase.of_string in
          match Option.bind phase Phase.stage with
          | None -> conflict "The stored simulation audit has an invalid phase"
          | Some stage ->
              let day field legacy =
                match member field after with
                | `Null -> member "day" legacy |> to_int
                | value -> to_int value
              in
              ok
                {
                  transaction_id;
                  stage;
                  completion = member "completion" after |> completion_of_json;
                  game_ids = member "games" after |> to_list |> List.map to_int;
                  injuries = member "injuries" after |> to_int;
                  from_day = day "fromDay" before;
                  through_day = day "throughDay" after;
                  cancelled = member "cancelled" after |> to_bool;
                }
      with Yojson.Json_error _ | Type_error _ | Invalid_argument _ ->
        conflict "The stored simulation audit is unreadable")
  | _ -> conflict "The stored simulation audit is incomplete"

let playoff_completion before after =
  let finished rows = List.filter (fun row -> Option.is_some row.winner) rows in
  let earlier = List.map (fun row -> row.row_id) (finished before) in
  let completed =
    List.filter (fun row -> not (List.mem row.row_id earlier)) (finished after)
  in
  let completed_rounds =
    List.map (fun row -> row.series.round) completed
    |> List.sort_uniq compare
    |> List.filter (round_won after)
  in
  let champion_team_id =
    List.find_map
      (fun row -> if row.series.round = Finals then row.winner else None)
      after
  in
  let season_completed = Option.is_some champion_team_id in
  {
    stage_completed = season_completed;
    completed_series_ids = List.map (fun row -> row.row_id) completed;
    completed_rounds;
    season_completed;
    champion_team_id;
  }

let stage_completion stage_completed =
  {
    stage_completed;
    completed_series_ids = [];
    completed_rounds = [];
    season_completed = false;
    champion_team_id = None;
  }

let execute db (season : season) ~cancelled command =
  match Phase.stage season.phase with
  | None ->
      conflict
        "Simulation is available during the regular season and postseason"
  | Some stage ->
      let* regular_count, regular_length, _ =
        stage_bounds db season Regular_season
      in
      let* () = require_regular_schedule db season regular_count in
      if stage = Regular_season then
        let* stranded =
          collect db Q.stranded_regular_days (season.id, season.regular_day)
        in
        let* () =
          match stranded with
          | [] -> ok ()
          | days ->
              conflict
                (Printf.sprintf
                   "Pending regular-season games on days %s must be \
                    rescheduled after day %d"
                   (String.concat ", " (List.map string_of_int days))
                   season.regular_day)
        in
        let* target = pure (regular_target season regular_length command) in
        if target <= season.regular_day then
          conflict "No remaining days match this simulation command"
        else
          let* calibration = calibration db in
          let* progress =
            regular db season ~calibration ~length:regular_length ~cancelled
              ~target
          in
          let* pending = find db Q.regular_pending season.id in
          let completion =
            stage_completion
              (pending = 0 && progress.checkpoint >= regular_length)
          in
          ok (stage, season.regular_day, progress, completion)
      else
        let* play_in = games db season Play_in in
        let* _, openings = play_in_openings db season in
        let* () = validate_play_in openings play_in in
        let* before, scheduled =
          if stage = Play_in then ok ([], play_in)
          else
            let* series = list_series db season in
            let* playoffs = games db season Playoffs in
            let* () = validate_playoffs db season series playoffs in
            ok (series, playoffs)
        in
        let* pending = pending_postseason stage before command scheduled in
        if pending = [] then
          conflict "No pending games match this simulation command"
        else
          let* _, play_in_length, play_in_day =
            stage_bounds db season Play_in
          in
          let* _, _, playoffs_day = stage_bounds db season Playoffs in
          let checkpoint = regular_length + play_in_day + playoffs_day in
          let* calibration = calibration db in
          let* progress =
            postseason db season stage ~calibration ~regular_length
              ~play_in_length ~checkpoint ~initial_round:(active_round before)
              ~cancelled command pending
          in
          let* completion =
            if stage = Playoffs then
              let* after = list_series db season in
              ok (playoff_completion before after)
            else
              let* results = games db season stage in
              ok
                (stage_completion
                   (List.length results = 6
                   && List.for_all
                        (fun game -> Option.is_some (winner game))
                        results))
          in
          ok (stage, checkpoint, progress, completion)

let run db ~season_id ~snapshot_file ?actor_note ?(cancelled = fun () -> false)
    command =
  if
    (not (Filename.is_relative snapshot_file))
    || List.exists
         (fun part -> part = "" || part = "." || part = "..")
         (String.split_on_char '/' snapshot_file)
  then invalid "A durable relative snapshot key is required"
  else
    transaction db (fun () ->
        let* prior = find_opt db Q.audit_by_snapshot snapshot_file in
        match prior with
        | Some (transaction_id, prior_season, "SIM_RUN", before, after, None)
          when prior_season = season_id ->
            replay transaction_id command before after
        | Some _ ->
            conflict
              "The snapshot key already belongs to another or rolled-back \
               action"
        | None ->
            let* season = season db season_id in
            let* stage, checkpoint, progress, completion =
              execute db season ~cancelled command
            in
            remember db season ~snapshot_file ~actor_note ~command ~stage
              ~completion ~checkpoint progress)
