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
  protect (fun () ->
      let* _ = season db season_id in
      let* rows = collect db Q.seeds season_id in
      ok
        (List.map
           (fun (team_id, conference_seed, playoff_seed) ->
             ({ team_id; conference_seed; playoff_seed } : Seed.t))
           rows))

let game_seed (season : season) key =
  Random_stream.derive ~start_year:season.year ~season_seed:season.seed key

let prepare_regular_season_in_transaction db ~season_id =
  let* season = season db season_id in
  let* count, last_day, _ = stage_bounds db season Regular_season in
  if count = 1312 then ok last_day
  else if count <> 0 then
    conflict "The existing regular-season schedule is incomplete"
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
          insert_game db season Regular_season ~day:game.day ~home:game.home.id
            ~away:game.away.id ~seed:game.seed ())
        schedule
    in
    ok
      (List.fold_left
         (fun last (game : scheduled_game) -> max last game.day)
         0 schedule)

let prepare_regular_season db ~season_id =
  transaction db (fun () -> prepare_regular_season_in_transaction db ~season_id)

let require_regular_complete db (season : season) =
  let* count, last_day, _ = stage_bounds db season Regular_season in
  let* pending = find db Q.regular_pending season.id in
  if count = 1312 && pending = 0 && season.regular_day >= last_day then ok ()
  else conflict "Finish the regular season before the play-in"

let insert_play_in db season ~day (game : postseason_game) =
  let seed = game_seed season (Play_in_game game.slot) in
  insert_game db season Play_in ~day ~home:game.home_id ~away:game.away_id ~seed
    ~slot:game.slot ()

let prepare_play_in_in_transaction db ~season_id =
  let* season = season db season_id in
  let* () = require_regular_complete db season in
  let* existing, _, _ = stage_bounds db season Play_in in
  if existing >= 4 then ok ()
  else if existing <> 0 then
    conflict "The existing play-in bracket is incomplete"
  else
    let* teams = teams db in
    let* scores = regular_finals db season in
    let opening conference =
      let rows = Rankings.standings ~conference teams scores in
      let* games =
        pure
          (Postseason.opening_play_in conference
             (List.map (fun row -> row.team.id) rows))
      in
      let* () =
        iter
          (fun row ->
            exec db Q.conference_seed (season.id, row.team.id, row.rank))
          rows
      in
      iter (insert_play_in db season ~day:1) games
    in
    let* () = opening East in
    opening West

let prepare_play_in db ~season_id =
  transaction db (fun () -> prepare_play_in_in_transaction db ~season_id)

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

let advance_play_in db season game =
  let* games = games db season Play_in in
  let matches = play_in_matches games and winners = play_in_winners games in
  let maybe_insert conference =
    let* result =
      pure (Postseason.deciding_play_in conference matches winners)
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
  |> List.sort compare |> List.map snd

let next_bracket db season ~winners =
  let* teams = teams db in
  let* scores = regular_finals db season in
  let* seeds = collect db Q.seeds (season : season).id in
  let east = playoff_seeds East teams seeds
  and west = playoff_seeds West teams seeds in
  let league_order =
    Rankings.standings teams scores |> List.map (fun row -> row.team.id)
  in
  pure (Postseason.bracket ~east ~west ~league_order ~winners)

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

let schedule_series_game db season ~day ~series_id ~number (series : series) =
  let home, away =
    if Postseason.higher_seed_hosts number then
      (series.higher_id, series.lower_id)
    else (series.lower_id, series.higher_id)
  in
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

let prepare_playoffs_in_transaction db ~season_id =
  let* season = season db season_id in
  let* existing = list_series db season in
  if List.length existing >= 8 then ok ()
  else if existing <> [] then
    conflict "The existing playoff bracket is incomplete"
  else
    let* teams = teams db in
    let* seeds = collect db Q.seeds season_id in
    let* games = games db season Play_in in
    let winners = play_in_winners games in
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
          if List.sort Int.compare (List.map fst direct) <> [ 1; 2; 3; 4; 5; 6 ]
          then conflict "The conference standings have not been seeded"
          else
            iter
              (fun (rank, id) -> exec db Q.playoff_seed (rank, season_id, id))
              (direct @ [ (7, seven); (8, eight) ])
      | _ -> conflict "Finish all play-in games before opening the playoffs"
    in
    if
      List.length games <> 6
      || List.exists (fun game -> Option.is_none (winner game)) games
    then conflict "Finish all play-in games before opening the playoffs"
    else
      let* () = seed_conference East in
      let* () = seed_conference West in
      let* matchups = next_bracket db season ~winners:[] in
      iter (open_series db season ~day:1) matchups

let prepare_playoffs db ~season_id =
  transaction db (fun () -> prepare_playoffs_in_transaction db ~season_id)

let advance_playoffs db (season : season) (game : game) =
  let* series = list_series db season in
  match
    ( List.find_opt (fun row -> Some row.row_id = game.series_id) series,
      game.number )
  with
  | Some current, Some number ->
      let* games = games db season Playoffs in
      let wins team_id =
        List.fold_left
          (fun count (game : game) ->
            if
              game.series_id = Some current.row_id && winner game = Some team_id
            then count + 1
            else count)
          0 games
      in
      let higher = wins current.series.higher_id
      and lower = wins current.series.lower_id in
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
        let round_complete =
          List.for_all
            (fun row ->
              row.series.round <> current.series.round
              || Option.is_some row.winner)
            series
        in
        if (not round_complete) || current.series.round = Finals then ok ()
        else
          let winners =
            List.filter_map
              (fun row ->
                Option.map (fun id -> (row.series.slot, id)) row.winner)
              series
          in
          let* matchups = next_bracket db season ~winners in
          let next =
            List.filter
              (fun (matchup : series) ->
                not
                  (List.exists
                     (fun row -> row.series.slot = matchup.slot)
                     series))
              matchups
          in
          let last_day =
            List.fold_left
              (fun latest (game : game) -> max latest game.day)
              0 games
          in
          iter (open_series db season ~day:(last_day + 2)) next
  | _ -> conflict "Playoff game is missing its series or game number"

let run_lottery_in_transaction db ~season_id =
  let* season = season db season_id in
  if season.year <= 2026 then
    conflict
      "Use the published order and League Office assignments for the 2026 \
       opening draft"
  else
    let* stored = collect db Q.lottery season_id in
    if List.length stored = 16 && Option.is_some season.lottery_seed then
      ok
        (List.map
           (fun (team_id, slot, weight) ->
             ({ team_id; slot; weight } : lottery_pick))
           stored)
    else if stored <> [] || Option.is_some season.lottery_seed then
      conflict "The stored draft lottery is incomplete"
    else
      let* previous = find_opt db Q.previous_season (season.year - 1) in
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
          if List.length entries <> 32 then
            conflict "The prior season is missing its postseason seeds"
          else
            let seed = game_seed season Lottery in
            let* picks = pure (Postseason.lottery ~seed entries) in
            let* () =
              iter
                (fun (pick : lottery_pick) ->
                  exec db Q.update_lottery
                    (season_id, pick.team_id, pick.slot, pick.weight))
                picks
            in
            let* () = exec db Q.mark_lottery (seed, season_id) in
            ok picks
      | None -> conflict "The prior season must be complete before the lottery"

let run_lottery db ~season_id =
  transaction db (fun () -> run_lottery_in_transaction db ~season_id)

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
  day : int;
  cancelled : bool;
}

let init day = { games = []; teams = []; injuries = 0; day; cancelled = false }

let add_result ~day progress (game : game) (result : game_result) =
  {
    progress with
    games = game.id :: progress.games;
    teams = game.home :: game.away :: progress.teams;
    injuries = progress.injuries + List.length result.injuries;
    day = max day progress.day;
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

let regular db (season : season) ~calibration ~length ~cancelled command =
  let* target = pure (regular_target season length command) in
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
        play_day { progress with day } (day + 1)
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

let postseason db season stage ~calibration ~regular_length ~play_in_length
    ~from_day ~cancelled command =
  let offset =
    regular_length + if stage = Playoffs then play_in_length else 0
  in
  let* original_series =
    if stage = Playoffs then list_series db season else ok []
  in
  let initial_round = active_round original_series in
  let rec play_day progress =
    let* games = games db season stage in
    let* series = if stage = Playoffs then list_series db season else ok [] in
    let pending =
      List.filter (fun game -> Option.is_none (winner game)) games
    in
    let* pending = pure (filter_pending stage series command pending) in
    if
      command = Finish_round && stage = Playoffs
      && active_round series <> initial_round
    then ok progress
    else
      match pending with
      | [] -> ok progress
      | first :: _ ->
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
              play_day progress
  in
  play_day (init from_day)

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
    ~completion ~from_day progress =
  let* ending = Store.season db season.id in
  let game_ids = List.rev progress.games in
  let before =
    `Assoc
      [
        ("phase", `String (Phase.to_string season.phase));
        ("day", `Int from_day);
        ("command", `String (command_name command));
        ("tradeDeadlinePassed", `Bool season.deadline);
      ]
  in
  let after =
    `Assoc
      [
        ("phase", `String (Phase.to_string ending.phase));
        ("day", `Int progress.day);
        ("tradeDeadlinePassed", `Bool ending.deadline);
        ("games", `List (List.map (fun id -> `Int id) game_ids));
        ("injuries", `Int progress.injuries);
        ("cancelled", `Bool progress.cancelled);
        ("completion", completion_json completion);
      ]
  in
  let notes =
    if game_ids = [] then "Cancelled simulation before any games"
    else
      Printf.sprintf "Simulated %d games through day %d" (List.length game_ids)
        progress.day
  in
  let* transaction_id =
    find db Q.audit
      ( season.id,
        notes,
        Yojson.Safe.to_string before,
        Yojson.Safe.to_string after,
        progress.day,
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
      through_day = progress.day;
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
              ok
                {
                  transaction_id;
                  stage;
                  completion = member "completion" after |> completion_of_json;
                  game_ids = member "games" after |> to_list |> List.map to_int;
                  injuries = member "injuries" after |> to_int;
                  from_day = member "day" before |> to_int;
                  through_day = member "day" after |> to_int;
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
    |> List.filter (fun round ->
        List.for_all
          (fun row -> row.series.round <> round || Option.is_some row.winner)
          after)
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
  let* regular_count, regular_length, _ =
    stage_bounds db season Regular_season
  in
  let* calibration = calibration db in
  match Phase.stage season.phase with
  | Some Regular_season ->
      if regular_count <> 1312 then
        conflict "Open the regular-season schedule before simulating games"
      else
        let* progress =
          regular db season ~calibration ~length:regular_length ~cancelled
            command
        in
        let* pending = find db Q.regular_pending season.id in
        let completion =
          stage_completion (pending = 0 && progress.day >= regular_length)
        in
        ok (Regular_season, season.regular_day, progress, completion)
  | Some ((Play_in | Playoffs) as stage) ->
      let* play_in_count, play_in_length, play_in_day =
        stage_bounds db season Play_in
      in
      let* playoffs_count, _, playoffs_day = stage_bounds db season Playoffs in
      if play_in_count < 4 || (stage = Playoffs && playoffs_count < 8) then
        conflict
          "Open the appropriate postseason bracket before simulating games"
      else
        let day = regular_length + play_in_day + playoffs_day in
        let* before =
          if stage = Playoffs then list_series db season else ok []
        in
        let* progress =
          postseason db season stage ~calibration ~regular_length
            ~play_in_length ~from_day:day ~cancelled command
        in
        let* completion =
          if stage = Playoffs then
            let* after = list_series db season in
            ok (playoff_completion before after)
          else
            let* play_in = games db season stage in
            ok
              (stage_completion
                 (List.length play_in = 6
                 && List.for_all
                      (fun game -> Option.is_some (winner game))
                      play_in))
        in
        ok (stage, day, progress, completion)
  | None ->
      conflict
        "Simulation is available during the regular season and postseason"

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
            let* stage, from_day, progress, completion =
              execute db season ~cancelled command
            in
            if progress.games = [] && not progress.cancelled then
              conflict "No pending games match this simulation command"
            else
              remember db season ~snapshot_file ~actor_note ~command ~stage
                ~completion ~from_day progress)
