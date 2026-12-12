open Db
open Engine.Db
open Engine.Phase

type mode =
  | Day
  | Week
  | To_deadline
  | To_end_of_season
  | Next
  | Series
  | Round
  | Postseason

type plan = {
  mode : mode;
  command : command;
  from_day : int;
  to_day : int;
  game_count : int;
  upper_bound : bool;
}

let modes =
  [
    ("DAY", Day);
    ("WEEK", Week);
    ("TO_DEADLINE", To_deadline);
    ("TO_END_OF_SEASON", To_end_of_season);
    ("NEXT_GAME", Next);
    ("FINISH_SERIES", Series);
    ("FINISH_ROUND", Round);
    ("FINISH_PLAYOFFS", Postseason);
  ]

let mode_name mode = List.find (fun (_, kind) -> kind = mode) modes |> fst

let parse ~start body =
  let keys =
    if start then
      [ "mode"; "seriesId"; "confirmed"; "confirmation"; "planVersion" ]
    else [ "mode"; "seriesId" ]
  in
  let body = Input.object_ ~allow_actor:start keys "body" body in
  let mode =
    Input.require "mode" (Input.enum_field (List.map fst modes)) body
    |> Fun.flip List.assoc modes
  in
  let series_id = Input.optional "seriesId" Input.positive_int_field body in
  if series_id <> None && mode <> Series then
    Error.invalid ~field:"seriesId" "seriesId only applies to FINISH_SERIES.";
  (if start then
     match mode with
     | Day | Next -> ()
     | To_deadline | To_end_of_season | Postseason ->
         Input.confirmation "FINISH" body
     | Week | Series | Round ->
         if Input.optional "confirmed" Input.a_bool body <> Some true then
           Error.invalid ~field:"confirmed"
             "Confirm the simulation before starting it.");
  (mode, series_id)

let regular_plan db season mode command =
  let+ work =
    Engine_backend.preview_regular db ~season_id:season.League.id command
  in
  {
    mode;
    command;
    from_day = work.first_day;
    to_day = work.last_day;
    game_count = work.game_count;
    upper_bound = false;
  }

let playoff_rounds = Engine.Postseason.round_series

let playoff_round_number round =
  List.find_index
    (fun (candidate, _) -> Engine_backend.round candidate = round)
    playoff_rounds
  |> Option.get

let postseason_plan db season mode series_id =
  let stage = if season.League.phase = Play_in then "PLAY_IN" else "PLAYOFFS" in
  let allowed =
    if mode = Series || mode = Postseason then [ Playoffs ]
    else [ Play_in; Playoffs ]
  in
  League.demand_phase season allowed;
  let* pending =
    rows db
      [ "day"; "seriesId"; "seriesGameNumber"; "round" ]
      {sql|
        SELECT g.day,g.seriesId,g.seriesGameNumber,s.round FROM Game g LEFT JOIN PlayoffSeries s ON s.id=g.seriesId
        WHERE g.seasonId=? AND g.stage=? AND g.status='SCHEDULED'
          AND (? IS NULL OR g.seriesId=?) ORDER BY g.day,g.id
      |sql}
      [ int season.id; text stage; option int series_id; option int series_id ]
  in
  let first =
    match pending with
    | first :: _ -> first
    | [] -> Error.conflict "No postseason game is scheduled for this action."
  in
  let first_day = League.integer "day" first in
  let games_left game =
    Engine.Postseason.series_games + 1 - League.integer "seriesGameNumber" game
  in
  let series_end game =
    League.integer "day" game
    + (Engine.Postseason.series_spacing * (games_left game - 1))
  in
  let* command, last_day, game_count, upper_bound =
    match mode with
    | Next -> Lwt.return (Next_game, first_day, 1, false)
    | Series ->
        Lwt.return
          ( Finish_series (League.integer "seriesId" first),
            series_end first,
            games_left first,
            true )
    | Round when stage = "PLAY_IN" ->
        let+ played =
          scalar_int db
            "SELECT COUNT(*) AS value FROM Game WHERE seasonId=? AND \
             stage='PLAY_IN' AND status='FINAL'"
            [ int season.id ]
        in
        ( Finish_round,
          Engine.Postseason.play_in_last_day,
          Engine.Postseason.play_in_games - played,
          false )
    | Round | Postseason ->
        let round = League.string "round" first in
        let active =
          List.filter (fun row -> League.string "round" row = round) pending
        in
        let last =
          List.fold_left
            (fun last game -> max last (series_end game))
            first_day active
        in
        let count =
          List.fold_left (fun count game -> count + games_left game) 0 active
        in
        if mode = Round then Lwt.return (Finish_round, last, count, true)
        else
          let future =
            List.drop (playoff_round_number round + 1) playoff_rounds
          in
          let future_games =
            List.fold_left
              (fun total (_, series) ->
                total + (Engine.Postseason.series_games * series))
              0 future
          in
          Lwt.return
            ( Finish_playoffs,
              last
              + Engine.Postseason.series_games
                * Engine.Postseason.series_spacing * List.length future,
              count + future_games,
              true )
    | Day | Week | To_deadline | To_end_of_season ->
        invalid_arg "Expected a postseason mode"
  in
  let+ offset =
    scalar_int db
      ("SELECT "
      ^ Games.calendar_offset ~stage:"?" ~season:"s.id"
      ^ " AS value FROM SimSeason s WHERE id=?")
      [ text stage; int season.id ]
  in
  {
    mode;
    command;
    from_day = first_day + offset;
    to_day = last_day + offset;
    game_count;
    upper_bound;
  }

let plan db season (mode, series_id) =
  match mode with
  | Day -> regular_plan db season mode (Days 1)
  | Week -> regular_plan db season mode (Days 7)
  | To_deadline -> regular_plan db season mode To_trade_deadline
  | To_end_of_season -> regular_plan db season mode To_regular_season_end
  | Next | Series | Round | Postseason ->
      postseason_plan db season mode series_id

let plan_version db season plan =
  let+ revision =
    scalar_int db
      {sql|SELECT COALESCE(MAX(id),0) AS value FROM LeagueTransaction
        WHERE kind IN ('SIM_RUN','POSTSEASON_REVEAL','PHASE_CHANGE','ROLLBACK')|sql}
      []
  in
  let target = match plan.command with Finish_series id -> id | _ -> 0 in
  let cursor =
    Printf.sprintf "%d:%s:%d:%d:%b:%d:%s:%d:%d:%d:%d" season.League.id
      (Engine.Phase.to_string season.phase)
      season.day season.public_day season.deadline revision
      (mode_name plan.mode) target plan.from_day plan.to_day plan.game_count
  in
  Digestif.SHA256.(digest_string cursor |> to_hex)

let preview db season _req body =
  let* plan = plan db season (parse ~start:false body) in
  let+ version = plan_version db season plan in
  Json.(
    obj
      [
        ("mode", string (mode_name plan.mode));
        ("fromDay", int plan.from_day);
        ("toDay", int plan.to_day);
        ("gameCount", int plan.game_count);
        ("upperBound", bool plan.upper_bound);
        ("planVersion", string version);
      ])

type state = Running | Completed | Cancelled | Failed of Error.t

type job = {
  id : int;
  plan : plan;
  mutable state : state;
  mutable cancellation : bool;
  mutable completed_batches : int;
  mutable run : run option;
}

type jobs = { items : (int, job) Hashtbl.t; mutable next : int }

let job_retention = 64

let jobs () =
  {
    items = Hashtbl.create 32;
    next = int_of_float (Unix.gettimeofday () *. 1000.);
  }

let job_json job =
  let state, error =
    match job.state with
    | Running -> ("RUNNING", Json.null)
    | Completed -> ("COMPLETED", Json.null)
    | Cancelled -> ("CANCELLED", Json.null)
    | Failed error -> ("FAILED", Error.json error)
  in
  let game_ids = Option.fold ~none:[] ~some:(fun run -> run.game_ids) job.run in
  let from_day, to_day =
    match job.run with
    | Some { from_day; through_day; _ } -> (from_day, through_day)
    | None -> (job.plan.from_day, job.plan.to_day)
  in
  Json.(
    obj
      [
        ("id", int job.id);
        ("mode", string (mode_name job.plan.mode));
        ("status", string state);
        ("fromDay", int from_day);
        ("toDay", int to_day);
        ("gameCount", int job.plan.game_count);
        ("upperBound", bool job.plan.upper_bound);
        ("completedGames", int (List.length game_ids));
        ("completedBatches", int job.completed_batches);
        ("gameIds", ints game_ids);
        ("auditId", option (fun run -> int run.transaction_id) job.run);
        ( "stage",
          option (fun run -> string (Engine_backend.stage run.stage)) job.run );
        ("injuries", option (fun run -> int run.injuries) job.run);
        ( "completion",
          option Engine.Db.completion_json
            (Option.bind job.run (fun run -> run.completion)) );
        ("error", error);
      ])

let lookup jobs req =
  let id = Input.param_id req in
  match Hashtbl.find_opt jobs.items id with
  | None ->
      Error.not_found
        "That simulation job is unavailable. Check the audit log for completed \
         runs."
  | Some job -> job

let job_view req job =
  match job.run with
  | None -> Lwt.return (job_json job)
  | Some run ->
      Db.read req (fun db ->
          let* active =
            scalar_int db
              "SELECT EXISTS(SELECT 1 FROM LeagueTransaction WHERE id=? AND \
               kind='SIM_RUN' AND rolledBackById IS NULL) AS value"
              [ int run.transaction_id ]
          in
          if active <> 0 then
            if run.stage <> Engine.Regular_season then Lwt.return (job_json job)
            else
              let+ matchups =
                rows db
                  [ "id"; "day"; "awayTeam"; "homeTeam" ]
                  {sql|SELECT g.id,g.day,a.abbreviation AS awayTeam,h.abbreviation AS homeTeam
                FROM Game g JOIN Team a ON a.id=g.awayTeamId JOIN Team h ON h.id=g.homeTeamId
                WHERE g.id IN (SELECT value FROM json_each(?))|sql}
                  [ text (Json.to_string (Json.ints run.game_ids)) ]
              in
              Json.extend (job_json job) [ ("matchups", Json.list matchups) ]
          else
            let error =
              Error.make `Conflict "SIMULATION_ROLLED_BACK"
                "This simulation was rolled back."
            in
            Lwt.return
            @@ job_json
                 {
                   job with
                   state = Failed error;
                   run = None;
                   completed_batches = 0;
                 })

let get jobs req = job_view req (lookup jobs req)

let cancel jobs req body =
  let _ = Input.object_ [] "body" body in
  let job = lookup jobs req in
  (match job.state with Running -> job.cancellation <- true | _ -> ());
  job_view req job

let launch office jobs req body =
  let mode = parse ~start:true body in
  let actor = Input.actor body in
  let expected_version =
    Input.require "planVersion" (Input.string_field ~max:64) body
  in
  let stale () =
    Error.conflict ~code:"SIMULATION_PLAN_STALE"
      "The simulation plan changed. Preview it again before confirming."
  in
  let* () = Office.start_simulation office in
  Lwt.catch
    (fun () ->
      let* season, plan =
        Db.use req (fun db ->
            transaction db (fun db ->
                let* season = League.current db in
                let* plan =
                  Lwt.catch
                    (fun () -> plan db season mode)
                    (function
                      | Error.Api error when error.status = `Conflict ->
                          stale ()
                      | error -> Lwt.fail error)
                in
                let+ current = plan_version db season plan in
                if current <> expected_version then stale ();
                (season, plan)))
      in
      jobs.next <- jobs.next + 1;
      let job =
        {
          id = jobs.next;
          plan;
          state = Running;
          cancellation = false;
          completed_batches = 0;
          run = None;
        }
      in
      Hashtbl.add jobs.items job.id job;
      Hashtbl.filter_map_inplace
        (fun id item ->
          if id <= jobs.next - job_retention then None else Some item)
        jobs.items;
      let cancelled () = job.cancellation in
      let on_batch () = job.completed_batches <- job.completed_batches + 1 in
      Lwt.async (fun () ->
          Lwt.finalize
            (fun () ->
              Lwt.catch
                (fun () ->
                  let* run =
                    Office.without_lost_snapshot office
                      (fun ((snapshot_file, _) as checkpoint) ->
                        Db.use req (fun db ->
                            transaction ~write:true db (fun db ->
                                let* run =
                                  Engine_backend.run db ~season_id:season.id
                                    ~snapshot_file ~actor_note:actor ~cancelled
                                    ~on_batch plan.command
                                in
                                let* () = Office.record_digest db checkpoint in
                                let* () =
                                  if
                                    run.stage = Engine.Regular_season
                                    && run.game_ids <> []
                                  then
                                    Office.publish_injuries db season
                                      ~source:run.transaction_id run.game_ids
                                  else Lwt.return_unit
                                in
                                let* latest = League.current db in
                                let+ () =
                                  if latest.deadline && not season.deadline then
                                    Free_agency.expire_bids db season
                                  else Lwt.return_unit
                                in
                                run)))
                  in
                  job.run <- Some run;
                  office.invalidate ();
                  let+ () = Office.prune office req in
                  job.state <- (if run.cancelled then Cancelled else Completed))
                (fun error ->
                  let public =
                    match error with
                    | Error.Api error -> error
                    | exn ->
                        Dream.error (fun log ->
                            log "Simulation failed: %s" (Printexc.to_string exn));
                        Error.make `Internal_Server_Error "INTERNAL_ERROR"
                          "The simulation failed."
                  in
                  job.state <- Failed public;
                  Lwt.return_unit))
            (fun () ->
              Office.stop_simulation office;
              Lwt.return_unit));
      Http.json ~status:`Accepted (job_json job))
    (fun exn ->
      Office.stop_simulation office;
      Lwt.fail exn)

let private_playoffs db season =
  let+ games =
    Games.list ~visibility:Private db
      "g.seasonId=? AND g.stage<>'REGULAR_SEASON' ORDER BY day,g.id"
      [ int season.League.id ]
  in
  Json.obj [ ("seasonYear", Json.int season.year); ("games", Json.list games) ]

let reveal db season _req body =
  League.demand_phase season [ Play_in; Playoffs ];
  let body = Input.object_ ~allow_actor:true [ "gameIds" ] "body" body in
  let ids =
    Input.require "gameIds"
      (Input.an_array ~max:112 Input.positive_int_field)
      body
    |> Input.unique "gameIds"
  in
  if ids = [] then Error.invalid ~field:"gameIds" "Supply at least one game ID.";
  let stage = if season.League.phase = Play_in then "PLAY_IN" else "PLAYOFFS" in
  let* games =
    rows db [ "id"; "seriesId" ]
      {sql|
        SELECT id,seriesId FROM Game WHERE id IN (SELECT value FROM json_each(?)) AND seasonId=?
          AND stage=? AND status='FINAL' AND revealedAt IS NULL ORDER BY day,id
      |sql}
      [ text (Json.to_string (Json.ints ids)); int season.id; text stage ]
  in
  if List.length games <> List.length ids then
    Error.conflict
      "Every game must be an unrevealed final in the current postseason phase.";
  let reveal_game game =
    let game_id = League.integer "id" game in
    let* visible =
      scalar_int db
        ("SELECT COUNT(*) AS value FROM Game g WHERE g.id=? AND "
       ^ Games.visible)
        [ int game_id ]
    in
    if visible <> 1 then
      Error.conflict "Reveal the preceding playoff or play-in games first.";
    let* () =
      exec db
        ("UPDATE Game SET revealedAt=" ^ now ^ " WHERE id=?")
        [ int game_id ]
    in
    match Json.get "seriesId" game with
    | `Int series_id ->
        exec db
          ("UPDATE PlayoffSeries SET revealedAt=" ^ now
         ^ {sql|
            WHERE id=? AND winnerTeamId IS NOT NULL AND ? = (
              SELECT COUNT(*) FROM Game g WHERE g.seriesId=PlayoffSeries.id AND g.revealedAt IS NOT NULL
                AND (CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END)=PlayoffSeries.winnerTeamId)
          |sql}
          )
          [ int series_id; int Engine.Postseason.wins_to_clinch ]
    | _ -> Lwt.return_unit
  in
  let+ () = Lwt_list.iter_s reveal_game games in
  let result =
    Json.obj [ ("revealedGameIds", Json.list (List.map (Json.get "id") games)) ]
  in
  Office.change ~kind:Postseason_reveal ~revealed_games:ids
    ~summary:"Revealed postseason results." ~after:result result

let validate_rosters db season =
  let+ teams =
    query db
      ("WITH payroll AS (" ^ League.payroll_sql
     ^ {sql|),
      roster_checks AS (
        SELECT r.teamId, COUNT(c.playerId) AS contracted,
          SUM(c.playerId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM Injury i WHERE i.seasonId=? AND i.playerId=r.playerId AND i.gamesRemaining>0)) AS healthy
        FROM RosterSpot r LEFT JOIN PlayerContract c ON c.playerId=r.playerId
          AND |sql}
      ^ Engine.Contract.effective ~contract:"c" ~year:"?"
      ^ {sql| GROUP BY r.teamId)
      SELECT json_quote(t.abbreviation) FROM Team t JOIN payroll p ON p.teamId=t.id
      LEFT JOIN roster_checks c ON c.teamId=t.id
      WHERE p.rosterCount<? OR p.rosterCount>? OR p.spent>? OR p.rosterCount<>COALESCE(c.contracted,0)
        OR COALESCE(c.healthy,0)<? ORDER BY t.abbreviation
    |sql}
      )
      [
        int season.League.year;
        int season.year;
        Null;
        int season.id;
        int season.year;
        int season.year;
        int season.roster_min;
        int season.roster_max;
        int season.salary_cap;
        int League.minimum_lineup;
      ]
  in
  if teams <> [] then
    Error.conflict
      ~details:Json.(obj [ ("teams", list teams) ])
      "Resolve roster, active contract, lineup and cap violations before \
       opening the season."

let open_regular db season =
  let* () = validate_rosters db season in
  let+ _ = Engine_backend.schedule db ~season_id:season.League.id in
  Regular_season

let require_public_games db season stage =
  let+ hidden =
    scalar_int db
      {sql|SELECT EXISTS(SELECT 1 FROM Game WHERE seasonId=? AND stage=? AND
        (status<>'FINAL' OR revealedAt IS NULL)) AS value|sql}
      [ int season.League.id; text stage ]
  in
  if hidden <> 0 then
    Error.conflict "Finish and reveal the required games before advancing."

let activate_next db season =
  let* next =
    maybe db [ "id" ] "SELECT id FROM SimSeason WHERE startYear=?"
      [ int (season.League.year + 1) ]
  in
  let id =
    match next with
    | Some row -> League.integer "id" row
    | None -> Error.conflict "The committee has completed its final season."
  in
  let* carryover =
    rows db
      [ "playerId"; "oldListing"; "expired" ]
      {sql|
        WITH expired AS (SELECT playerId FROM PlayerContract WHERE endSeasonYear < ?)
        SELECT playerId,NULL AS oldListing,1 AS expired FROM expired
        UNION ALL
        SELECT f.playerId,f.id AS oldListing,0 AS expired FROM FreeAgent f
        WHERE f.seasonId=? AND f.status<>'SIGNED'
          AND NOT EXISTS (SELECT 1 FROM RosterSpot r WHERE r.playerId=f.playerId)
          AND NOT EXISTS (SELECT 1 FROM expired e WHERE e.playerId=f.playerId)
      |sql}
      [ int (season.year + 1); int season.id ]
  in
  let cohort = text (Json.to_string (Json.list carryover)) in
  let* () =
    exec db
      {sql|
        INSERT INTO FreeAgent(seasonId,playerId,status)
        SELECT ?,json_extract(value,'$.playerId'),'AVAILABLE' FROM json_each(?) WHERE true
        ON CONFLICT(seasonId, playerId) DO NOTHING
      |sql}
      [ int id; cohort ]
  in
  let* () =
    exec db
      {sql|INSERT OR IGNORE INTO FreeAgentAllowedTeam(freeAgentId,teamId)
        SELECT next.id,allowed.teamId FROM json_each(?) carry
        JOIN FreeAgentAllowedTeam allowed ON allowed.freeAgentId=json_extract(carry.value,'$.oldListing')
        JOIN FreeAgent next ON next.playerId=json_extract(carry.value,'$.playerId') AND next.seasonId=?|sql}
      [ cohort; int id ]
  in
  let expired =
    List.filter_map
      (fun row ->
        if League.integer "expired" row = 1 then
          Some (League.integer "playerId" row)
        else None)
      carryover
    |> Json.ints |> Json.to_string |> text
  in
  let* () =
    exec db
      "DELETE FROM RosterSpot WHERE playerId IN (SELECT value FROM \
       json_each(?))"
      [ expired ]
  in
  let* () =
    exec db
      "DELETE FROM PlayerContract WHERE playerId IN (SELECT value FROM \
       json_each(?))"
      [ expired ]
  in
  let* () =
    exec db
      "UPDATE Injury SET gamesRemaining=0 WHERE seasonId=? AND gamesRemaining>0"
      [ int season.id ]
  in
  let+ () =
    exec db "UPDATE LeagueSettings SET currentSeasonId=? WHERE id=1" [ int id ]
  in
  (Offseason, id)

let next_phase db season =
  match season.League.phase with
  | Expansion_draft ->
      let+ complete =
        scalar_int db
          "SELECT COUNT(*) AS value FROM ExpansionDraft WHERE seasonId=? AND \
           completedAt IS NOT NULL"
          [ int season.id ]
      in
      if complete <> 1 then Error.conflict "Complete the expansion draft first.";
      (Draft, season.id)
  | Offseason -> Lwt.return (Draft_lottery, season.id)
  | Draft_lottery ->
      let+ revealed =
        scalar_int db
          "SELECT lotteryRevealedCount AS value FROM SimSeason WHERE id=?"
          [ int season.id ]
      in
      if revealed <> Engine.Draft_rules.lottery_slots then
        Error.conflict "Run and reveal the full draft lottery before advancing.";
      (Draft, season.id)
  | Draft ->
      let* counts =
        one db [ "assets"; "unfinished" ]
          "SELECT COUNT(*) AS assets, COUNT(*) FILTER (WHERE status IN \
           ('AVAILABLE','UNRESOLVED')) AS unfinished FROM DraftPick WHERE \
           draftYear=?"
          [ int season.year ]
      in
      if
        League.integer "assets" counts <> Engine.Draft_rules.picks
        || League.integer "unfinished" counts <> 0
      then Error.conflict "Complete the two-round NBA draft before advancing.";
      if season.year = Engine.Draft_rules.opening_year then
        let+ phase = open_regular db season in
        (phase, season.id)
      else Lwt.return (Free_agency, season.id)
  | Free_agency ->
      let* pending = Bids.count db (Bids.Season season.id) in
      if pending <> 0 then
        Error.conflict
          "Decide or close all pending free-agent bids before advancing.";
      let+ phase = open_regular db season in
      (phase, season.id)
  | Regular_season ->
      let* () = require_public_games db season "REGULAR_SEASON" in
      let+ () = Engine_backend.play_in db ~season_id:season.id in
      (Play_in, season.id)
  | Play_in ->
      let* () = require_public_games db season "PLAY_IN" in
      let+ () = Engine_backend.playoffs db ~season_id:season.id in
      (Playoffs, season.id)
  | Playoffs ->
      let* finished =
        scalar_int db
          "SELECT COUNT(*) AS value FROM PlayoffSeries WHERE seasonId=? AND \
           revealedAt IS NOT NULL"
          [ int season.id ]
      in
      let expected =
        List.fold_left (fun total (_, count) -> total + count) 0 playoff_rounds
      in
      if finished <> expected then
        Error.conflict "Finish and reveal all playoff series first.";
      let+ () = Trades.expire_pending db season in
      (Complete, season.id)
  | Complete -> activate_next db season

let validate_advance season body =
  let body =
    Input.object_ ~allow_actor:true
      [ "confirmation"; "expectedPhase"; "expectedSeasonYear" ]
      "body" body
  in
  Input.confirmation "ADVANCE" body;
  let expected =
    Input.require "expectedPhase" (Input.enum_field League.phases) body
  in
  let year = Input.require "expectedSeasonYear" Input.positive_int_field body in
  if
    year <> season.League.year
    || Some season.phase <> Engine.Phase.of_string expected
  then
    Error.conflict ~code:"INVALID_PHASE"
      "The current season or phase changed. Refresh the dashboard."

let advance db season _req body =
  validate_advance season body;
  let* phase, season_id = next_phase db season in
  let phase = Engine.Phase.to_string phase in
  let* () =
    exec db
      "UPDATE SimSeason SET phase=?,tradeDeadlinePassed=CASE WHEN ? ='PLAY_IN' \
       THEN 1 ELSE tradeDeadlinePassed END WHERE id=?"
      [ text phase; text phase; int season_id ]
  in
  let+ updated = League.current db in
  let result = League.status updated in
  Office.change ~kind:Phase_change ~public:true
    ~summary:("Advanced the league to " ^ phase ^ ".")
    ~before:(League.status season) ~after:result result
