open Db
open Engine.Db
open Engine.Phase

type plan = {
  mode : string;
  command : command;
  from_day : int;
  to_day : int;
  game_count : int;
}

let modes =
  [
    "DAY";
    "WEEK";
    "TO_DEADLINE";
    "TO_END_OF_SEASON";
    "NEXT_GAME";
    "FINISH_SERIES";
    "FINISH_ROUND";
    "FINISH_PLAYOFFS";
  ]

let parse ~start body =
  let keys =
    if start then [ "mode"; "seriesId"; "confirmed"; "confirmation" ]
    else [ "mode"; "seriesId" ]
  in
  let body = Input.object_ ~allow_actor:start keys "body" body in
  let mode = Input.require "mode" (Input.enum_field modes) body in
  let series_id = Input.optional "seriesId" Input.int_field body in
  if series_id <> None && mode <> "FINISH_SERIES" then
    Error.invalid "seriesId only applies to FINISH_SERIES.";
  if start then (
    if List.mem mode [ "TO_END_OF_SEASON"; "FINISH_PLAYOFFS" ] then
      Input.confirmation "FINISH" body;
    if
      List.mem mode [ "WEEK"; "TO_DEADLINE"; "FINISH_SERIES"; "FINISH_ROUND" ]
      && Input.optional "confirmed" Input.a_bool body <> Some true
    then Error.invalid "Confirm the simulation before starting it.");
  (mode, series_id)

let regular_plan db season mode =
  League.demand_phase season [ Regular_season ];
  let command, days =
    match mode with
    | "DAY" -> (Days 1, 1)
    | "WEEK" -> (Days 7, 7)
    | "TO_DEADLINE" -> (To_trade_deadline, 10000)
    | _ -> (To_regular_season_end, 10000)
  in
  let* row =
    one db
      [ "fromDay"; "toDay"; "gameCount" ]
      {sql|
        SELECT MIN(day) AS fromDay,MAX(day) AS toDay,COUNT(*) AS gameCount FROM Game
        WHERE seasonId=? AND stage='REGULAR_SEASON' AND status='SCHEDULED' AND day <= ?
      |sql}
      [ int season.id; int (season.day + days) ]
  in
  let count = League.integer "gameCount" row in
  if count = 0 then
    Error.conflict "No regular-season games are scheduled in this range.";
  Lwt.return
    {
      mode;
      command;
      from_day = League.integer "fromDay" row;
      to_day = League.integer "toDay" row;
      game_count = count;
    }

let postseason_plan db season mode series_id =
  let stage = if season.League.phase = Play_in then "PLAY_IN" else "PLAYOFFS" in
  League.demand_phase season
    (if List.mem mode [ "FINISH_SERIES"; "FINISH_PLAYOFFS" ] then [ Playoffs ]
     else [ Play_in; Playoffs ]);
  let* pending =
    rows db [ "day"; "seriesId" ]
      {sql|
        SELECT day,seriesId FROM Game WHERE seasonId=? AND stage=? AND status='SCHEDULED'
          AND (? IS NULL OR seriesId=?) ORDER BY day,id
      |sql}
      [ int season.id; text stage; option int series_id; option int series_id ]
  in
  let first =
    match pending with
    | first :: _ -> first
    | [] -> Error.conflict "No postseason game is scheduled for this action."
  in
  let first_day = League.integer "day" first in
  let* command, extra_days, game_count =
    match mode with
    | "NEXT_GAME" -> Lwt.return (Next_game, 0, 1)
    | "FINISH_SERIES" ->
        let id = League.integer "seriesId" first in
        let+ played =
          scalar_int db
            "SELECT COUNT(*) AS value FROM Game WHERE seriesId=? AND \
             status='FINAL'"
            [ int id ]
        in
        (Finish_series id, 2 * (6 - played), 7 - played)
    | "FINISH_ROUND" when stage = "PLAY_IN" ->
        let+ played =
          scalar_int db
            "SELECT COUNT(*) AS value FROM Game WHERE seasonId=? AND \
             stage='PLAY_IN' AND status='FINAL'"
            [ int season.id ]
        in
        (Finish_round, max 0 (3 - first_day), 6 - played)
    | "FINISH_ROUND" ->
        let id = League.integer "seriesId" first in
        let+ count =
          scalar_int db
            {sql|SELECT 7 * COUNT(DISTINCT s.id) - COUNT(g.id) AS value FROM PlayoffSeries s
                 LEFT JOIN Game g ON g.seriesId=s.id AND g.status='FINAL'
                 WHERE s.seasonId=? AND s.winnerTeamId IS NULL
                   AND s.round=(SELECT round FROM PlayoffSeries WHERE id=?)|sql}
            [ int season.id; int id ]
        in
        (Finish_round, 12, count)
    | _ ->
        let+ played =
          scalar_int db
            "SELECT COUNT(*) AS value FROM Game WHERE seasonId=? AND \
             stage='PLAYOFFS' AND status='FINAL'"
            [ int season.id ]
        in
        (Finish_playoffs, 52, 105 - played)
  in
  let+ offset =
    scalar_int db
      {sql|SELECT COALESCE(MAX(CASE WHEN stage='REGULAR_SEASON' THEN day END),0)
           + CASE WHEN ? ='PLAYOFFS' THEN COALESCE(MAX(CASE WHEN stage='PLAY_IN' THEN day END),0) ELSE 0 END AS value
           FROM Game WHERE seasonId=?|sql}
      [ text stage; int season.id ]
  in
  {
    mode;
    command;
    from_day = first_day + offset;
    to_day = first_day + offset + extra_days;
    game_count;
  }

let plan db season (mode, series_id) =
  if List.mem mode [ "DAY"; "WEEK"; "TO_DEADLINE"; "TO_END_OF_SEASON" ] then
    regular_plan db season mode
  else postseason_plan db season mode series_id

let preview db season _req body =
  let+ plan = plan db season (parse ~start:false body) in
  Json.(
    obj
      [
        ("mode", string plan.mode);
        ("fromDay", int plan.from_day);
        ("toDay", int plan.to_day);
        ("gameCount", int plan.game_count);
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

let jobs () =
  {
    items = Hashtbl.create 32;
    next = int_of_float (Unix.gettimeofday () *. 1000.);
  }

let completion_json (completion : Engine.Db.completion) =
  Json.(
    obj
      [
        ("stageCompleted", bool completion.stage_completed);
        ("completedSeriesIds", ints completion.completed_series_ids);
        ( "completedRounds",
          strings (List.map Engine_backend.round completion.completed_rounds) );
        ("seasonCompleted", bool completion.season_completed);
        ("championTeamId", option int completion.champion_team_id);
      ])

let job_json job =
  let state, error =
    match job.state with
    | Running -> ("RUNNING", Json.null)
    | Completed -> ("COMPLETED", Json.null)
    | Cancelled -> ("CANCELLED", Json.null)
    | Failed error -> ("FAILED", Error.json error)
  in
  let game_ids = Option.fold ~none:[] ~some:(fun run -> run.game_ids) job.run in
  let to_day =
    Option.fold ~none:job.plan.to_day ~some:(fun run -> run.through_day) job.run
  in
  Json.(
    obj
      [
        ("id", int job.id);
        ("mode", string job.plan.mode);
        ("status", string state);
        ("fromDay", int job.plan.from_day);
        ("toDay", int to_day);
        ("gameCount", int job.plan.game_count);
        ("completedGames", int (List.length game_ids));
        ("completedBatches", int job.completed_batches);
        ("gameIds", ints game_ids);
        ("auditId", option (fun run -> int run.transaction_id) job.run);
        ( "stage",
          option (fun run -> string (Engine_backend.stage run.stage)) job.run );
        ("injuries", option (fun run -> int run.injuries) job.run);
        ( "completion",
          option completion_json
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

let get jobs req = job_json (lookup jobs req)

let cancel jobs req body =
  let _ = Input.object_ [] "body" body in
  let job = lookup jobs req in
  (match job.state with Running -> job.cancellation <- true | _ -> ());
  job_json job

let launch office jobs req body =
  let mode = parse ~start:true body in
  let actor = Input.actor body in
  let* () = Office.start_simulation office in
  Lwt.catch
    (fun () ->
      let* season, plan =
        Dream.sql req (fun db ->
            transaction db (fun db ->
                let* season = League.current db in
                let+ plan = plan db season mode in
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
        (fun id item -> if id < jobs.next - 64 then None else Some item)
        jobs.items;
      let batch_started = ref false in
      let cancel_at_boundary () =
        if !batch_started then
          job.completed_batches <- job.completed_batches + 1;
        batch_started := not job.cancellation;
        job.cancellation
      in
      Lwt.async (fun () ->
          Lwt.finalize
            (fun () ->
              Lwt.catch
                (fun () ->
                  let* run =
                    Office.without_lost_snapshot office (fun snapshot_file ->
                        Dream.sql req (fun db ->
                            Engine_backend.run db ~season_id:season.id
                              ~snapshot_file ~actor_note:actor
                              ~cancelled:cancel_at_boundary plan.command))
                  in
                  if !batch_started && not run.cancelled then
                    job.completed_batches <- job.completed_batches + 1;
                  job.run <- Some run;
                  office.invalidate ();
                  let+ () = Dream.sql req (Office.prune office) in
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
    rows ~booleans:[ "revealed" ] db Games.fields
      ({sql|
        SELECT g.id,s.startYear AS seasonYear,g.stage,|sql}
     ^ Games.game_day
     ^ {sql| AS day,h.abbreviation AS homeTeam,
          a.abbreviation AS awayTeam,g.status,g.homeScore,g.awayScore,g.overtimePeriods,
          g.revealedAt IS NOT NULL AS revealed,g.playInSlot,g.seriesId,g.seriesGameNumber
        FROM Game g JOIN SimSeason s ON g.seasonId=s.id JOIN Team h ON h.id=g.homeTeamId
        JOIN Team a ON a.id=g.awayTeamId WHERE g.seasonId=? AND g.stage<>'REGULAR_SEASON'
        ORDER BY day,g.id
      |sql}
      )
      [ int season.League.id ]
  in
  Json.obj [ ("seasonYear", Json.int season.year); ("games", Json.list games) ]

let reveal db season _req body =
  League.demand_phase season [ Play_in; Playoffs ];
  let body = Input.object_ ~allow_actor:true [ "gameIds" ] "body" body in
  let ids =
    Input.require "gameIds" (Input.an_array ~max:112 Input.int_field) body
    |> Input.unique "gameIds"
  in
  if ids = [] then Error.invalid "Supply at least one game ID.";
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
            WHERE id=? AND winnerTeamId IS NOT NULL AND 4 = (
              SELECT COUNT(*) FROM Game g WHERE g.seriesId=PlayoffSeries.id AND g.revealedAt IS NOT NULL
                AND (CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END)=PlayoffSeries.winnerTeamId)
          |sql}
          )
          [ int series_id ]
    | _ -> Lwt.return_unit
  in
  let+ () = Lwt_list.iter_s reveal_game games in
  let result =
    Json.obj [ ("revealedGameIds", Json.list (List.map (Json.get "id") games)) ]
  in
  Office.change ~kind:"POSTSEASON_REVEAL"
    ~summary:"Revealed postseason results." ~after:result result

let validate_rosters db season =
  let* caps = League.caps db season in
  let invalid =
    List.filter_map
      (fun (id, (count, used)) ->
        if
          count < season.League.roster_min
          || count > season.roster_max || used > season.salary_cap
        then Some id
        else None)
      caps
  in
  match invalid with
  | [] -> Lwt.return_unit
  | _ ->
      let+ teams =
        query db
          "SELECT json_quote(abbreviation) FROM Team WHERE id IN (SELECT value \
           FROM json_each(?)) ORDER BY abbreviation"
          [ text (Json.to_string (Json.ints invalid)) ]
      in
      Error.conflict
        ~details:Json.(obj [ ("teams", list teams) ])
        "Resolve roster and cap violations before opening the season."

let open_regular db season =
  let* () = validate_rosters db season in
  let+ _ = Engine_backend.schedule db ~season_id:season.League.id in
  Regular_season

let confirmed_finals db season stage total =
  let+ finals =
    scalar_int db
      "SELECT COUNT(*) AS value FROM Game WHERE seasonId=? AND stage=? AND \
       status='FINAL' AND revealedAt IS NOT NULL"
      [ int season.League.id; text stage ]
  in
  if finals <> total then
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
  let* () =
    exec db
      {sql|
        INSERT INTO FreeAgent(seasonId,playerId,status)
        SELECT ?, playerId, 'AVAILABLE' FROM (
          SELECT playerId FROM PlayerContract WHERE endSeasonYear < ?
          UNION
          SELECT f.playerId FROM FreeAgent f WHERE f.seasonId = ? AND f.status <> 'SIGNED'
            AND NOT EXISTS (SELECT 1 FROM RosterSpot r WHERE r.playerId=f.playerId)
        ) WHERE 1
        ON CONFLICT(seasonId, playerId) DO NOTHING
      |sql}
      [ int id; int (season.year + 1); int season.id ]
  in
  let* () =
    exec db
      "DELETE FROM RosterSpot WHERE playerId IN (SELECT playerId FROM \
       PlayerContract WHERE endSeasonYear < ?)"
      [ int (season.year + 1) ]
  in
  let* () =
    exec db "DELETE FROM PlayerContract WHERE endSeasonYear < ?"
      [ int (season.year + 1) ]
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
      if revealed <> 16 then
        Error.conflict "Run and reveal the full draft lottery before advancing.";
      (Draft, season.id)
  | Draft ->
      let* unfinished =
        scalar_int db
          "SELECT COUNT(*) AS value FROM DraftPick WHERE draftYear=? AND \
           status IN ('AVAILABLE','UNRESOLVED')"
          [ int season.year ]
      in
      let* assets =
        scalar_int db "SELECT COUNT(*) AS value FROM DraftPick WHERE draftYear=?"
          [ int season.year ]
      in
      if assets <> 64 || unfinished <> 0 then
        Error.conflict "Complete the two-round NBA draft before advancing.";
      if season.year = 2026 then
        let+ phase = open_regular db season in
        (phase, season.id)
      else Lwt.return (Free_agency, season.id)
  | Free_agency ->
      let* pending =
        scalar_int db
          "SELECT COUNT(*) AS value FROM FreeAgentBid b JOIN FreeAgent f ON \
           f.id=b.freeAgentId WHERE f.seasonId=? AND b.status='PENDING'"
          [ int season.id ]
      in
      if pending <> 0 then
        Error.conflict
          "Decide or close all pending free-agent bids before advancing.";
      let+ phase = open_regular db season in
      (phase, season.id)
  | Regular_season ->
      let* () = confirmed_finals db season "REGULAR_SEASON" 1312 in
      let+ () = Engine_backend.play_in db ~season_id:season.id in
      (Play_in, season.id)
  | Play_in ->
      let* () = confirmed_finals db season "PLAY_IN" 6 in
      let+ () = Engine_backend.playoffs db ~season_id:season.id in
      (Playoffs, season.id)
  | Playoffs ->
      let+ finished =
        scalar_int db
          "SELECT COUNT(*) AS value FROM PlayoffSeries WHERE seasonId=? AND \
           revealedAt IS NOT NULL"
          [ int season.id ]
      in
      if finished <> 15 then
        Error.conflict "Finish and reveal all playoff series first.";
      (Complete, season.id)
  | Complete -> activate_next db season

let advance db season _req body =
  let body =
    Input.object_ ~allow_actor:true
      [ "confirmation"; "expectedPhase" ]
      "body" body
  in
  Input.confirmation "ADVANCE" body;
  let expected =
    Input.require "expectedPhase" (Input.enum_field League.phases) body
  in
  if Some season.League.phase <> Engine.Phase.of_string expected then
    Error.conflict ~code:"INVALID_PHASE"
      "The current phase changed. Refresh the dashboard.";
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
  Office.change ~kind:"PHASE_CHANGE" ~public:true
    ~summary:("Advanced the league to " ^ phase ^ ".")
    ~before:(League.status season) ~after:result result
