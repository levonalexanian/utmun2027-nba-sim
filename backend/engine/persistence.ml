open Domain
open Domain.Game_types
open Domain.Standings_types
open Domain.Lottery_types
open Store

type audit_entry = Store.audit_entry = {
  season_id : int;
  kind : Audit_kind.t;
  summary : string;
  before : Yojson.Safe.t option;
  after : Yojson.Safe.t option;
  sim_day : int;
  public : bool;
  actor : string option;
  snapshot : string option;
  player : int option;
  trade : int option;
  pick : int option;
  bid : int option;
  expansion : int option;
  reverts : int option;
  teams : int list;
}

let write_audit = Store.write_audit

type connection = Store.connection

type error = Store.error =
  | Invalid of string
  | Conflict of string
  | Database of Caqti_error.t

exception Transaction_cleanup_failed = Store.Transaction_cleanup_failed

let error_message = Store.error_message

include League_state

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

type lottery_plan = { picks : lottery_pick list; worst_first : int list }

let run_lottery_plan db ~season_id =
  transaction db (fun () ->
      let* season = season db season_id in
      if season.year <= Draft_rules.opening_year then
        conflict
          "Use the published order and League Office assignments for the 2026 \
           opening draft"
      else
        let* _, entries = lottery_pool db season.year in
        let worst_first =
          List.map (fun (team : lottery_team) -> team.team_id) entries
        in
        let* tickets = from_database (Postseason.lottery_tickets entries) in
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
          = List.init Draft_rules.lottery_slots (( + ) 1)
          && List.length stored = List.length picks
          && List.sort compare
               (List.map
                  (fun (pick : lottery_pick) -> (pick.team_id, pick.weight))
                  picks)
             = List.sort compare tickets
        in
        if complete && Option.is_some season.lottery_seed then
          ok { picks; worst_first }
        else if stored <> [] || Option.is_some season.lottery_seed then
          conflict "The stored draft lottery is incomplete"
        else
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
          ok { picks; worst_first })

let run_lottery db ~season_id =
  let* plan = run_lottery_plan db ~season_id in
  ok plan.picks

include Simulation_record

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

type regular_preview = { first_day : int; last_day : int; game_count : int }
type regular_work = { length : int; target : int; pending : game list }

let regular_work db (season : season) command =
  let* count, length, _ = stage_bounds db season Regular_season in
  let* () = require_regular_schedule db season count in
  let* stranded =
    collect db Q.stranded_regular_days (season.id, season.regular_day)
  in
  let* () =
    match stranded with
    | [] -> ok ()
    | days ->
        conflict
          (Printf.sprintf
             "Pending regular-season games on days %s must be rescheduled \
              after day %d"
             (String.concat ", " (List.map string_of_int days))
             season.regular_day)
  in
  let* target = pure (regular_target season length command) in
  if target <= season.regular_day then
    conflict "No remaining days match this simulation command"
  else
    let* pending = pending_regular_days db season target in
    ok { length; target; pending }

let preview_regular db ~season_id command =
  let* season = season db season_id in
  if season.phase <> Phase.Regular_season then
    conflict "The regular season is not open"
  else
    let* work = regular_work db season command in
    let first_day, last_day =
      match work.pending with
      | [] -> (season.regular_day + 1, work.target)
      | first :: rest ->
          ( first.day,
            List.fold_left (fun _ (game : game) -> game.day) first.day rest )
    in
    ok { first_day; last_day; game_count = List.length work.pending }

let regular db (season : season) ~calibration ~cancelled ~on_batch work =
  let rec day_games day = function
    | (game : game) :: rest when game.day = day ->
        let matches, later = day_games day rest in
        (game :: matches, later)
    | pending -> ([], pending)
  in
  let rec play_day progress day pending =
    if day > work.target then ok progress
    else
      let* () = yield () in
      if cancelled () then ok { progress with cancelled = true }
      else
        let games, later = day_games day pending in
        let play progress game =
          let* result =
            simulate db season Regular_season ~calibration
              ~regular_length:work.length ~play_in_length:0 game
          in
          ok (add_result ~day progress game result)
        in
        let* progress = fold_games play progress games in
        let* () =
          exec db Q.advance_regular
            (day, season.deadline || day = work.length, season.id)
        in
        on_batch ();
        play_day { progress with checkpoint = day } (day + 1) later
  in
  play_day (init season.regular_day) (season.regular_day + 1) work.pending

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
    ~checkpoint ~initial_round ~cancelled ~on_batch command pending =
  let offset = Game_sql.calendar_offset stage ~regular_length ~play_in_length in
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
              if stage = Play_in then advance_play_in db season
              else advance_playoffs db season game
            in
            ok (add_result ~day:(offset + game.day) progress game result)
          in
          if command = Next_game then (
            let* progress = play progress first in
            on_batch ();
            ok progress)
          else
            let* progress =
              fold_games play progress
                (List.filter
                   (fun (game : game) -> game.day = first.day)
                   pending)
            in
            on_batch ();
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

let execute db (season : season) ~cancelled ~on_batch command =
  match Phase.stage season.phase with
  | None ->
      conflict
        "Simulation is available during the regular season and postseason"
  | Some Regular_season ->
      let* work = regular_work db season command in
      let* calibration = calibration db in
      let* progress =
        regular db season ~calibration ~cancelled ~on_batch work
      in
      let* pending = find db Q.regular_pending season.id in
      let completion =
        stage_completion (pending = 0 && progress.checkpoint >= work.length)
      in
      ok (Regular_season, season.regular_day, progress, completion)
  | Some stage ->
      let* regular_count, regular_length, _ =
        stage_bounds db season Regular_season
      in
      let* () = require_regular_schedule db season regular_count in
      let* play_in = games db season Play_in in
      let* standings, openings = play_in_openings db season in
      let* () = validate_conference_seeds db season standings in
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
        let* _, play_in_length, play_in_day = stage_bounds db season Play_in in
        let* _, _, playoffs_day = stage_bounds db season Playoffs in
        let checkpoint = regular_length + play_in_day + playoffs_day in
        let* calibration = calibration db in
        let* progress =
          postseason db season stage ~calibration ~regular_length
            ~play_in_length ~checkpoint ~initial_round:(active_round before)
            ~cancelled ~on_batch command pending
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
    ?(on_batch = fun () -> ()) command =
  if
    (not (Filename.is_relative snapshot_file))
    || List.exists
         (fun part -> part = "" || part = "." || part = "..")
         (String.split_on_char '/' snapshot_file)
  then invalid "A durable relative snapshot key is required"
  else
    transaction db (fun () ->
        let* prior =
          find_opt db Q.audit_by_snapshot
            (snapshot_file, snapshot_digest snapshot_file)
        in
        match prior with
        | Some (transaction_id, prior_season, "SIM_RUN", before, after, None)
          when prior_season = season_id ->
            replay transaction_id command before after
        | Some _ ->
            conflict
              "The snapshot key already belongs to another or rolled-back \
               action"
        | None when Option.is_none (Checkpoint_key.of_string snapshot_file) ->
            invalid
              "A checkpoint key must be a 32-character hexadecimal basename \
               followed by .db"
        | None ->
            let* season = season db season_id in
            let* stage, checkpoint, progress, completion =
              execute db season ~cancelled ~on_batch command
            in
            remember db season ~snapshot_file ~actor_note ~command ~stage
              ~completion ~checkpoint progress)
