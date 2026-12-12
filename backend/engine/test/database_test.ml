open Engine
open Caqti_request.Infix
open Caqti_type
open Test_db

let fixture db_path prisma =
  migrate db_path prisma;
  let db = Sqlite3.db_open db_path in
  Fun.protect
    ~finally:(fun () ->
      if not (Sqlite3.db_close db) then
        failwith "Fixture connection remained open")
    (fun () ->
      let league =
        In_channel.with_open_text
          (input_file prisma "seed/00_league.sql")
          In_channel.input_all
      in
      sqlite_exec db "PRAGMA foreign_keys = ON";
      sqlite_exec db league;
      sqlite_exec db
        {|
        BEGIN IMMEDIATE;
        WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i < 12)
        INSERT INTO Player(id, slug, name, position, openingSalaryCost)
        SELECT Team.id * 100 + i, printf('fixture-%02d-%02d', Team.id, i),
          printf('Fixture Player %02d/%02d', Team.id, i),
          CASE i % 5 WHEN 1 THEN 'PG' WHEN 2 THEN 'SG' WHEN 3 THEN 'SF' WHEN 4 THEN 'PF' ELSE 'C' END, 1
        FROM Team, n;
        INSERT INTO RosterSpot(playerId, teamId, rotationOrder, isStarter)
        SELECT id, id / 100, id % 100, id % 100 <= 5 FROM Player;
        INSERT INTO PlayerRating(playerId, offense, defense, shooting, playmaking, rebounding, durability, overall)
        SELECT id, CASE id % 100 WHEN 1 THEN 88 ELSE 64 END, 66, 65, 61, 60, 76, 65 FROM Player;
        INSERT INTO PlayerContract(playerId, status, salaryCost, startSeasonYear)
        SELECT id, 'ACTIVE', 1, 2026 FROM Player;
        COMMIT;
      |})

type scenario = {
  db : Db.connection;
  exec : string -> unit Lwt.t;
  select_int : string -> int Lwt.t;
  in_phase :
    'a.
    string ->
    (Db.connection -> season_id:int -> ('a, Db.error) result Lwt.t) ->
    'a Lwt.t;
  snapshot : string -> unit Lwt.t;
  run : ?cancelled:(unit -> bool) -> string -> Db.command -> Db.run Lwt.t;
  assert_sql_int : int -> string -> unit Lwt.t;
}

let run_command db ~season_id ~snapshot_file ?cancelled command =
  Db.run db ~season_id
    ~snapshot_file:(fixture_key snapshot_file)
    ?cancelled command

let expect_conflict = function
  | Error (Db.Conflict _) -> ()
  | _ -> failwith "Expected a simulation conflict"

let expect_exception run check =
  Lwt.try_bind run
    (fun _ -> Lwt.fail_with "Expected an internal exception")
    (fun exn ->
      check exn;
      Lwt.return_unit)

let with_scenario directory path test =
  with_db path (fun db ->
      let module Conn = (val db : Caqti_lwt.CONNECTION) in
      let exec sql =
        let* result = Conn.exec ((unit ->. unit) sql) () in
        sql_result result
      in
      let select_int sql =
        let* result = Conn.find ((unit ->! int) sql) () in
        sql_result result
      in
      let in_phase phase prepare =
        let* () = exec "BEGIN IMMEDIATE" in
        Lwt.catch
          (fun () ->
            let* result = prepare db ~season_id:1 in
            let value = engine_unwrap result in
            let* set_phase =
              Conn.exec
                ((string ->. unit) "UPDATE SimSeason SET phase = ? WHERE id = 1")
                phase
            in
            let* () = sql_result set_phase in
            let* () = exec "COMMIT" in
            Lwt.return value)
          (fun error ->
            let trace = Printexc.get_raw_backtrace () in
            let* () =
              Lwt.catch (fun () -> exec "ROLLBACK") (fun _ -> Lwt.return_unit)
            in
            Printexc.raise_with_backtrace error trace)
      in
      let snapshot key =
        let path = Filename.concat directory (fixture_key key) in
        let* result = Conn.exec ((string ->. unit) "VACUUM INTO ?") path in
        sql_result result
      in
      let run ?cancelled snapshot_file command =
        let* () = snapshot snapshot_file in
        let* result =
          run_command db ~season_id:1 ~snapshot_file ?cancelled command
        in
        Lwt.return (engine_unwrap result)
      in
      let assert_sql_int expected sql =
        let* actual = select_int sql in
        if expected <> actual then
          failwith
            (Printf.sprintf "Expected %d, got %d for %s" expected actual sql);
        Lwt.return_unit
      in
      test { db; exec; select_int; in_phase; snapshot; run; assert_sql_int })

let temporary exec f =
  let* () = exec "BEGIN IMMEDIATE" in
  Lwt.finalize f (fun () -> exec "ROLLBACK")

let ids db sql =
  let module Conn = (val db : Caqti_lwt.CONNECTION) in
  let* result = Conn.collect_list ((unit ->* int) sql) () in
  sql_result result

let connection_modes directory _ =
  let path = Filename.concat directory "league.db" in
  let* result = Caqti_lwt_unix.connect (Sqlite_path.uri ~write:false path) in
  let* reader = sql_result result in
  let module Reader = (val reader : Caqti_lwt.CONNECTION) in
  let* () =
    Lwt.finalize
      (fun () ->
        let* timeout = Reader.find ((unit ->! int) "PRAGMA busy_timeout") () in
        let* timeout = sql_result timeout in
        assert_int 5000 timeout;
        let* teams =
          Reader.find ((unit ->! int) "SELECT COUNT(*) FROM Team") ()
        in
        let* teams = sql_result teams in
        assert_int 32 teams;
        let* denied =
          Reader.exec ((unit ->. unit) "UPDATE Team SET name=name") ()
        in
        assert (Result.is_error denied);
        Lwt.return_unit)
      Reader.disconnect
  in
  let missing = path ^ ".missing" in
  let* denied =
    Lwt.catch
      (fun () ->
        let* result = connection missing in
        Lwt.return (Result.is_error result))
      (function Sqlite3.Error _ -> Lwt.return_true | exn -> Lwt.fail exn)
  in
  assert (denied && not (Sys.file_exists missing));
  Lwt.return_unit

let store_result promise =
  let* result = promise in
  match result with
  | Ok v -> Lwt.return v
  | Error e -> failwith (Engine__Store.error_message e)

let lineup_inputs { db; exec; assert_sql_int; _ } =
  let module Store = Engine__Store in
  let* season = store_result (Store.season db 1) in
  let* later = store_result (Store.season db 2) in
  let* () =
    exec
      "UPDATE TeamStaff SET quality=CASE role WHEN 'HEAD_COACH' THEN 3 WHEN \
       'DEVELOPMENT' THEN 7 ELSE 9 END WHERE teamId=1"
  in
  let* () =
    exec
      "UPDATE TeamTactics SET \
       pace=-2,threePointEmphasis=1,loadManagement=2,defensiveFocus='INTERIOR',developmentPlan='SHOOTING' \
       WHERE teamId=1"
  in
  let* () =
    exec
      "INSERT INTO DraftProspect(id,playerId,draftYear,scoutingRank) VALUES \
       (1,101,2026,1),(2,102,2026,2)"
  in
  let* () =
    exec
      "INSERT INTO \
       DraftPick(draftYear,round,originalTeamId,ownerTeamId,status,pickNumber,selectedProspectId,moraleBoost) \
       VALUES(2026,1,2,1,'USED',1,1,1),(2026,1,3,1,'USED',2,2,1)"
  in
  let* () =
    Lwt_list.iter_s
      (fun (day, morale) ->
        let* tactics = store_result (Store.tactics db season day 1) in
        assert (
          tactics
          = {
              pace = -2;
              three_point_emphasis = 1;
              load_management = 2;
              defensive_focus = Interior;
              development = Shooting;
              coaching = 3;
              development_staff = 7;
              nutrition = 9;
              morale;
            });
        Lwt.return_unit)
      [ (1, 1.); (20, 0.05); (21, 0.) ]
  in
  let* other = store_result (Store.tactics db season 1 2) in
  let* next = store_result (Store.tactics db later 1 1) in
  assert (other.morale = 0. && next.morale = 0.);
  let* () =
    Lwt_list.iter_s
      (fun (stage, expected) ->
        assert_int expected
          (Engine__Game_sql.calendar_offset stage ~regular_length:165
             ~play_in_length:3);
        assert_sql_int expected
          ("SELECT "
          ^ Game_sql.stage_offset
              ~stage:("'" ^ Engine__Domain.stage_name stage ^ "'")
              ~regular_length:"165" ~play_in_length:"3"))
      Engine__Domain.[ (Regular_season, 0); (Play_in, 165); (Playoffs, 168) ]
  in
  let* () =
    exec
      {|INSERT INTO Game(id,seasonId,stage,day,playInSlot,homeTeamId,awayTeamId,status,seed,homeScore,awayScore)
    VALUES (1,1,'REGULAR_SEASON',163,NULL,2,3,'FINAL',1,101,99),
    (2,1,'REGULAR_SEASON',164,NULL,2,3,'FINAL',2,101,99),
    (3,1,'REGULAR_SEASON',165,NULL,2,3,'FINAL',3,101,99),
    (4,1,'PLAY_IN',1,'E-7-8',2,3,'FINAL',4,101,99),
    (5,1,'PLAY_IN',3,'E-8-SEED',2,3,'FINAL',5,101,99),
    (6,2,'REGULAR_SEASON',165,NULL,2,3,'FINAL',6,101,99)|}
  in
  let* () =
    Lwt_list.iter_s
      (fun game_id ->
        let line : Engine__Domain.Game_types.box_score =
          {
            player_id = 101;
            team_id = 2;
            starter = true;
            minutes = 30 + game_id;
            dnp_reason = None;
            points = 34;
            offensive_rebounds = 3;
            defensive_rebounds = 6;
            assists = 8;
            steals = 2;
            blocks = 1;
            turnovers = 4;
            fouls = 5;
            field_goals_made = 11;
            field_goals_attempted = 25;
            threes_made = 7;
            threes_attempted = 14;
            free_throws_made = 5;
            free_throws_attempted = 10;
            plus_minus = -13;
          }
        in
        store_result (Store.write_boxes db game_id [ line ]))
      [ 1; 2; 3; 4; 5; 6 ]
  in
  let* () =
    assert_sql_int 6
      {|SELECT COUNT(*) FROM BoxScoreLine WHERE playerId=101 AND teamId=2 AND isStarter AND minutes=30+gameId AND dnpReason IS NULL
    AND points=34 AND rebounds=9 AND offensiveRebounds=3 AND defensiveRebounds=6 AND assists=8 AND steals=2 AND blocks=1 AND turnovers=4 AND fouls=5
    AND fieldGoalsMade=11 AND fieldGoalsAttempted=25 AND threesMade=7 AND threesAttempted=14 AND freeThrowsMade=5 AND freeThrowsAttempted=10 AND plusMinus=-13|}
  in
  Lwt_list.iter_s
    (fun (calendar_day, expected) ->
      let* lineup =
        store_result
          (Store.lineup db season ~regular_length:165 ~play_in_length:3
             ~calendar_day 1)
      in
      assert_int expected (List.hd lineup.players).recent_minutes;
      Lwt.return_unit)
    [ (166, 65); (169, 35); (170, 35); (171, 0) ]

let atomic_audit { db; assert_sql_int; _ } =
  let entry : Db.audit_entry =
    {
      season_id = 1;
      kind = Audit_kind.Snapshot_created;
      summary = "Audit test";
      before = None;
      after = None;
      sim_day = 0;
      public = false;
      actor = None;
      snapshot = Some (fixture_key "test");
      player = None;
      trade = None;
      pick = None;
      bid = None;
      expansion = None;
      reverts = None;
      teams = [ 1; 9999 ];
    }
  in
  let* failed = Db.write_audit db entry in
  (match failed with
  | Error (Db.Database _) -> ()
  | _ -> failwith "Expected a foreign key error");
  let* () = assert_sql_int 0 "SELECT COUNT(*) FROM LeagueTransaction" in
  let* () = assert_sql_int 0 "SELECT COUNT(*) FROM LeagueTransactionTeam" in
  let* retry = Db.write_audit db { entry with teams = [ 1; 2 ] } in
  ignore (engine_unwrap retry);
  assert_sql_int 2 "SELECT COUNT(*) FROM LeagueTransactionTeam"

let schedule_and_store { db; exec; select_int; in_phase; assert_sql_int; _ } =
  let* () = assert_sql_int 1 "PRAGMA foreign_keys" in
  let* () =
    exec
      {|CREATE TRIGGER reject_schedule BEFORE INSERT ON Game
      WHEN (SELECT count(*) FROM Game) > 0 BEGIN SELECT RAISE(ABORT, 'partial schedule'); END|}
  in
  let* partial = Db.prepare_regular_season db ~season_id:1 in
  assert (Result.is_error partial);
  let* () = assert_sql_int 0 "SELECT count(*) FROM Game" in
  let* () = exec "DROP TRIGGER reject_schedule" in
  let* last = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  assert_int 164 last;
  let* () = assert_sql_int regular_game_count "SELECT COUNT(*) FROM Game" in
  let* last_game =
    select_int
      "SELECT id FROM Game WHERE stage = 'REGULAR_SEASON' ORDER BY day DESC, \
       id DESC LIMIT 1"
  in
  let* original_seed =
    select_int (Printf.sprintf "SELECT seed FROM Game WHERE id = %d" last_game)
  in
  let* () =
    exec (Printf.sprintf "UPDATE Game SET day = 165 WHERE id = %d" last_game)
  in
  let* rescheduled = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  assert_int 165 rescheduled;
  let* () =
    assert_sql_int original_seed
      (Printf.sprintf "SELECT seed FROM Game WHERE id = %d" last_game)
  in
  let* () =
    assert_sql_int 1
      (Printf.sprintf "SELECT count(*) FROM Game WHERE id = %d AND day = 165"
         last_game)
  in

  let* () = exec "BEGIN IMMEDIATE" in
  let* () =
    exec
      (Printf.sprintf
         {|UPDATE Game SET day = 166, awayTeamId = (SELECT MIN(id) FROM Team WHERE id <> Game.homeTeamId AND id <> Game.awayTeamId)
      WHERE id = %d|}
         last_game)
  in
  let* () = assert_sql_int regular_game_count "SELECT COUNT(*) FROM Game" in
  let* malformed = Db.prepare_regular_season db ~season_id:1 in
  expect_conflict malformed;
  let* bad_run =
    run_command db ~season_id:1 ~snapshot_file:"bad-schedule.db" (Db.Days 1)
  in
  expect_conflict bad_run;
  let* () = exec "ROLLBACK" in
  let* () = exec "BEGIN IMMEDIATE" in
  let* () =
    exec
      {|WITH e AS (SELECT id,row_number() OVER (ORDER BY id) AS n FROM Team WHERE conference='EAST'),
          w AS (SELECT id,row_number() OVER (ORDER BY id) AS n FROM Team WHERE conference='WEST'),
          flipped AS MATERIALIZED (
            SELECT g.id FROM Game g JOIN e ON e.n<=2 JOIN w ON w.n<=2
            WHERE (g.homeTeamId=e.id AND g.awayTeamId=w.id AND e.n=w.n)
               OR (g.homeTeamId=w.id AND g.awayTeamId=e.id AND e.n<>w.n))
        UPDATE Game SET (homeTeamId,awayTeamId)=(awayTeamId,homeTeamId)
        WHERE id IN (SELECT id FROM flipped)|}
  in
  let* () =
    assert_sql_int 32
      {|SELECT COUNT(*) FROM Team t WHERE
         (SELECT COUNT(*) FROM Game WHERE homeTeamId=t.id)=41
         AND (SELECT COUNT(*) FROM Game WHERE awayTeamId=t.id)=41|}
  in
  let* unbalanced = Db.prepare_regular_season db ~season_id:1 in
  expect_conflict unbalanced;
  let* () = exec "ROLLBACK" in
  let* () = exec "PRAGMA foreign_keys = OFF" in
  let* () = exec "BEGIN IMMEDIATE" in
  let* () =
    expect_exception
      (fun () -> Db.prepare_regular_season db ~season_id:1)
      (function
        | Failure message ->
            assert (
              String.starts_with ~prefix:"The simulation connection must enable"
                message)
        | exn -> raise exn)
  in
  let* () = exec "ROLLBACK" in
  let* () = exec "PRAGMA foreign_keys = ON" in
  let* () =
    exec
      {|CREATE TRIGGER ignored_game_final BEFORE UPDATE OF status ON Game
    BEGIN SELECT RAISE(IGNORE); END|}
  in
  let* ignored =
    run_command db ~season_id:1 ~snapshot_file:"ignored-game.db" (Db.Days 1)
  in
  expect_conflict ignored;
  let* () = assert_sql_int 0 "SELECT count(*) FROM BoxScoreLine" in
  let* () = exec "DROP TRIGGER ignored_game_final" in
  let* () =
    exec
      {|CREATE TRIGGER aborted_game_final BEFORE UPDATE OF status ON Game
    BEGIN SELECT RAISE(ROLLBACK, 'fixture lost savepoint'); END|}
  in
  let* () =
    expect_exception
      (fun () ->
        run_command db ~season_id:1 ~snapshot_file:"lost-savepoint.db"
          (Db.Days 1))
      (function
        | Db.Transaction_cleanup_failed message ->
            assert (
              String.starts_with ~prefix:"Simulation savepoint cleanup failed"
                message);
            assert (
              String.split_on_char '.' message
              |> List.exists (fun part ->
                  String.starts_with ~prefix:"Original failure:"
                    (String.trim part)))
        | exn -> raise exn)
  in
  let* () = assert_sql_int 0 "SELECT count(*) FROM BoxScoreLine" in
  assert_sql_int 0
    ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile IN ('"
    ^ fixture_key "bad-schedule.db"
    ^ "', '"
    ^ fixture_key "ignored-game.db"
    ^ "', '"
    ^ fixture_key "lost-savepoint.db"
    ^ "')")

let snapshots_and_cancellation directory
    { db; exec; select_int; in_phase; snapshot; run; assert_sql_int } =
  let* _ = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  let* second =
    select_int "SELECT id FROM Game WHERE day = 1 ORDER BY id LIMIT 1 OFFSET 1"
  in
  let* affected_team =
    select_int
      (Printf.sprintf "SELECT homeTeamId FROM Game WHERE id = %d" second)
  in
  let* () =
    exec
      (Printf.sprintf "DELETE FROM RosterSpot WHERE teamId = %d" affected_team)
  in
  let* () = snapshot "failed.db" in
  let* failure =
    run_command db ~season_id:1 ~snapshot_file:"failed.db" (Db.Days 1)
  in
  (match failure with
  | Error (Db.Invalid message) ->
      assert (
        String.ends_with ~suffix:"has fewer than five healthy players" message)
  | _ -> failwith "An invalid rotation should roll back the entire run");
  let* () =
    assert_sql_int 0 "SELECT count(*) FROM Game WHERE status = 'FINAL'"
  in
  let* () = assert_sql_int 0 "SELECT count(*) FROM BoxScoreLine" in
  let* () = assert_sql_int 0 "SELECT count(*) FROM Injury" in
  let* () =
    assert_sql_int 0
      ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile = '"
     ^ fixture_key "failed.db" ^ "'")
  in
  let* () =
    exec
      (Printf.sprintf
         {|INSERT INTO RosterSpot(playerId, teamId, rotationOrder, isStarter)
        SELECT id, id / 100, id %% 100, id %% 100 <= 5 FROM Player
        WHERE id / 100 = %d|}
         affected_team)
  in
  let checks = ref 0 in
  let cancelled () =
    incr checks;
    if !checks = 2 then invalid_arg "fixture cancellation callback";
    false
  in
  let* () = snapshot "exception.db" in
  let* () =
    expect_exception
      (fun () ->
        run_command db ~season_id:1 ~snapshot_file:"exception.db" ~cancelled
          (Db.Days 2))
      (function
        | Invalid_argument message
          when message = "fixture cancellation callback" ->
            ()
        | exn -> raise exn)
  in
  let* () =
    assert_sql_int 0 "SELECT count(*) FROM Game WHERE status = 'FINAL'"
  in
  let* () = assert_sql_int 0 "SELECT count(*) FROM BoxScoreLine" in
  let* () = snapshot "nested.db" in
  let* () = exec "BEGIN IMMEDIATE" in
  let* nested =
    run_command db ~season_id:1 ~snapshot_file:"nested.db" (Db.Days 1)
  in
  assert_int 8 (List.length (engine_unwrap nested).game_ids);
  let* () = exec "ROLLBACK" in
  let* () =
    assert_sql_int 0 "SELECT count(*) FROM Game WHERE status = 'FINAL'"
  in
  let* () =
    assert_sql_int 0
      ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile IN ('"
     ^ fixture_key "nested.db" ^ "', '" ^ fixture_key "exception.db" ^ "')")
  in
  let* () =
    exec
      {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
      SELECT awayTeamId * 100 + 1, 1, 'Fixture injury', 1, 1 FROM Game WHERE id = (SELECT id FROM Game WHERE day = 1 ORDER BY id LIMIT 1)|}
  in
  let* () =
    exec
      {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
      SELECT homeTeamId * 100 + 1, 1, 'Fixture injury before trade', 1, 1 FROM Game WHERE id = (SELECT id FROM Game WHERE day = 2 ORDER BY id LIMIT 1)|}
  in
  let* () =
    exec
      {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
      SELECT awayTeamId * 100 + 1, 1, 'Fixture injury duplicate', 2, 2 FROM Game WHERE id = (SELECT id FROM Game WHERE day = 1 ORDER BY id LIMIT 1)
      UNION ALL
      SELECT awayTeamId * 100 + 1, 2, 'Next season injury', 20, 20 FROM Game WHERE id = (SELECT id FROM Game WHERE day = 1 ORDER BY id LIMIT 1)|}
  in
  let* () =
    exec
      {|UPDATE RosterSpot SET teamId = (SELECT homeTeamId FROM Game WHERE id = (SELECT id FROM Game WHERE day = 1 ORDER BY id LIMIT 1)), rotationOrder = NULL
      WHERE playerId = (SELECT homeTeamId * 100 + 1 FROM Game WHERE id = (SELECT id FROM Game WHERE day = 2 ORDER BY id LIMIT 1))|}
  in
  let checks = ref 0 in
  let cancelled () =
    incr checks;
    !checks > 1
  in
  let* expected_ids =
    ids db "SELECT id FROM Game WHERE day=1 AND status='SCHEDULED' ORDER BY id"
  in
  let* first = run ~cancelled "first.db" (Db.Days 7) in
  assert first.cancelled;
  assert_int 1 first.from_day;
  assert_int 1 first.through_day;
  assert_int 8 (List.length first.game_ids);
  assert (first.game_ids = expected_ids);
  let* finals = ids db "SELECT id FROM Game WHERE status='FINAL' ORDER BY id" in
  assert (finals = expected_ids);
  let* replay =
    run_command db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 7)
  in
  assert (engine_unwrap replay = first);
  let* wrong_command =
    run_command db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 1)
  in
  expect_conflict wrong_command;
  let* () =
    assert_sql_int 1
      (Printf.sprintf
         "SELECT COUNT(*) FROM LeagueTransaction WHERE id=%d AND \
          kind='SIM_RUN' AND isPublic=0 AND snapshotFile='%s' AND \
          notes='Cancelled after simulating 8 games on day 1'"
         first.transaction_id (fixture_key "first.db"))
  in
  let* () =
    temporary exec (fun () ->
        let retry () =
          run_command db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 7)
        in
        let* () = exec "UPDATE LeagueTransaction SET snapshotFile=NULL" in
        let* replay = retry () in
        assert (engine_unwrap replay = first);
        let* wrong =
          run_command db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 2)
        in
        expect_conflict wrong;
        let* () =
          exec
            "INSERT INTO \
             LeagueTransaction(seasonId,kind,notes,simDay,revertsId) \
             VALUES(1,'ROLLBACK','Rollback',1,(SELECT id FROM \
             LeagueTransaction WHERE kind='SIM_RUN'))"
        in
        let* () =
          exec
            "UPDATE LeagueTransaction SET rolledBackById=(SELECT MAX(id) FROM \
             LeagueTransaction) WHERE kind='SIM_RUN'"
        in
        let* blocked = retry () in
        expect_conflict blocked;
        let* () =
          exec
            (Printf.sprintf
               "UPDATE LeagueTransaction SET snapshotFile='%s' WHERE \
                kind='SIM_RUN'"
               (fixture_key "first.db"))
        in
        let* blocked = retry () in
        expect_conflict blocked;
        let* () = assert_sql_int 2 "SELECT COUNT(*) FROM LeagueTransaction" in
        let* () =
          assert_sql_int 1 "SELECT regularSeasonDay FROM SimSeason WHERE id=1"
        in
        assert_sql_int 8 "SELECT COUNT(*) FROM Game WHERE status='FINAL'")
  in
  let* () =
    assert_sql_int 1
      ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile = '"
     ^ fixture_key "first.db" ^ "'")
  in
  let* () =
    assert_sql_int 2
      "SELECT count(*) FROM Injury WHERE description LIKE 'Fixture injury%' \
       AND gamesRemaining = 0"
  in
  let* () =
    assert_sql_int 2
      "SELECT count(*) FROM BoxScoreLine WHERE dnpReason LIKE 'Fixture \
       injury%' AND minutes = 0"
  in
  let* () =
    assert_sql_int 1
      "SELECT gamesRemaining FROM Injury WHERE description = 'Fixture injury \
       duplicate'"
  in
  let* () =
    assert_sql_int 20
      "SELECT gamesRemaining FROM Injury WHERE description = 'Next season \
       injury'"
  in
  let* () =
    assert_sql_int 1
      "SELECT count(*) FROM BoxScoreLine WHERE dnpReason = 'Fixture injury \
       duplicate'"
  in
  assert (
    first.stage = Regular_season
    && not (Option.get first.completion).stage_completed);
  let* () =
    assert_sql_int 8 "SELECT count(*) FROM Game WHERE revealedAt IS NOT NULL"
  in
  let* () =
    with_db
      (Filename.concat directory (fixture_key "first.db"))
      (fun (module Snapshot : Caqti_lwt.CONNECTION) ->
        let* before =
          Snapshot.find
            ((unit ->! int) "SELECT COUNT(*) FROM Game WHERE status = 'FINAL'")
            ()
        in
        let* before = sql_result before in
        assert_int 0 before;
        Lwt.return_unit)
  in
  let* () =
    exec
      ({|UPDATE LeagueTransaction SET snapshotFile='legacy-first.db',
        "after"=json_remove("after",'$.completion','$.fromDay','$.throughDay')
        WHERE snapshotFile='|}
     ^ fixture_key "first.db" ^ "'")
  in
  let* legacy =
    Db.run db ~season_id:1 ~snapshot_file:"legacy-first.db" (Db.Days 7)
  in
  assert (engine_unwrap legacy = { first with completion = None; from_day = 0 });
  Lwt.return_unit

let idle_and_stranded { db; exec; in_phase; run; assert_sql_int; _ } =
  let* _ = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  let* () = exec "UPDATE Game SET day = 165 WHERE day = 1" in
  let* early = run ~cancelled:(fun () -> true) "before-idle.db" (Db.Days 1) in
  assert (early.cancelled && early.game_ids = [] && early.through_day = 0);
  let* () =
    temporary exec (fun () ->
        let advanced = ref false in
        let snapshot_file = fixture_key "cancel-idle.db" in
        let* idle =
          Db.run db ~season_id:1 ~snapshot_file
            ~on_batch:(fun () -> advanced := true)
            ~cancelled:(fun () -> !advanced)
            (Db.Days 7)
        in
        let idle = engine_unwrap idle in
        assert (
          idle.cancelled && idle.game_ids = [] && idle.from_day = 1
          && idle.through_day = 1);
        let* replay = Db.run db ~season_id:1 ~snapshot_file (Db.Days 7) in
        assert (engine_unwrap replay = idle);
        let* () = exec "UPDATE Game SET day=166 WHERE day=3" in
        let* through =
          run_command db ~season_id:1 ~snapshot_file:"idle-end" (Db.Days 2)
        in
        let through = engine_unwrap through in
        assert_int 2 through.through_day;
        assert_sql_int 1
          (Printf.sprintf
             {|SELECT COUNT(*) FROM LeagueTransaction WHERE id=%d AND simDay=3 AND json_extract("after",'$.day')=3|}
             through.transaction_id))
  in
  let* idle = run "idle.db" (Db.Days 1) in
  assert ((not idle.cancelled) && idle.game_ids = []);
  assert_int 1 idle.from_day;
  assert_int 1 idle.through_day;
  let* replay =
    run_command db ~season_id:1 ~snapshot_file:"idle.db" (Db.Days 1)
  in
  assert (engine_unwrap replay = idle);
  let* () =
    assert_sql_int 1
      ("SELECT COUNT(*) FROM LeagueTransaction WHERE snapshotFile = '"
     ^ fixture_key "idle.db"
     ^ "' AND notes = 'Advanced to day 1 with no scheduled games'")
  in
  let* () = exec "BEGIN IMMEDIATE" in
  let* () =
    exec
      "UPDATE Game SET day = 1 WHERE id = (SELECT MIN(id) FROM Game WHERE day \
       = 165)"
  in
  let* stranded =
    run_command db ~season_id:1 ~snapshot_file:"stranded.db" (Db.Days 1)
  in
  (match stranded with
  | Error (Db.Conflict message) ->
      assert (
        String.starts_with ~prefix:"Pending regular-season games on days 1"
          message)
  | _ -> failwith "Expected stranded dates to be reported");
  let* () = exec "ROLLBACK" in
  let* following = run "after-idle.db" (Db.Days 1) in
  assert_int 2 following.from_day;
  assert_int 8 (List.length following.game_ids);
  assert_sql_int 2 "SELECT regularSeasonDay FROM SimSeason WHERE id = 1"

let verify_game_seeds db =
  let module Conn = (val db : Caqti_lwt.CONNECTION) in
  let* result =
    Conn.collect_list
      ((unit ->* t3 string (option int) int64)
         "SELECT COALESCE(g.playInSlot,p.slot),g.seriesGameNumber,g.seed FROM \
          Game g LEFT JOIN PlayoffSeries p ON p.id=g.seriesId WHERE \
          g.stage<>'REGULAR_SEASON'")
      ()
  in
  let* rows = sql_result result in
  List.iter
    (fun (slot, number, seed) ->
      let key =
        match number with
        | None -> "play-in|" ^ slot
        | Some n -> Printf.sprintf "playoffs|%s|%d" slot n
      in
      let hash =
        Digestif.SHA256.(
          digest_string ("nba-mun/v1|game|2026|202627|" ^ key) |> to_hex)
      in
      let expected =
        Int64.logand 0x1fffffffffffffL
          (Int64.of_string ("0x" ^ String.sub hash 0 14))
      in
      if seed <> expected then failwith ("Wrong game seed for " ^ key))
    rows;
  Lwt.return_unit

let season_progression
    { db; exec; select_int; in_phase; snapshot; run; assert_sql_int } =
  let* _ = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  let* last_id =
    select_int "SELECT id FROM Game ORDER BY day DESC,id DESC LIMIT 1"
  in
  let* () =
    exec (Printf.sprintf "UPDATE Game SET day = 165 WHERE id = %d" last_id)
  in
  let* _ = run "opening.db" (Db.Days 1) in
  let* dated = run "date.db" (Db.Through_date "2026-10-22") in
  assert_int 3 dated.through_day;
  let* before = run "day164" (Db.Days 161) in
  assert_int 164 before.through_day;
  let* () =
    assert_sql_int 0 "SELECT tradeDeadlinePassed FROM SimSeason WHERE id=1"
  in
  let* () =
    assert_sql_int 1 "SELECT COUNT(*) FROM Game WHERE status='SCHEDULED'"
  in
  let* finish = run "regular.db" Db.To_trade_deadline in
  assert (finish.game_ids = [ last_id ]);
  assert_int 165 finish.through_day;
  assert_int 1288 (List.length before.game_ids + List.length finish.game_ids);
  let* () =
    assert_sql_int 1 "SELECT tradeDeadlinePassed FROM SimSeason WHERE id = 1"
  in
  let* () =
    assert_sql_int regular_game_count
      "SELECT count(*) FROM Game WHERE revealedAt IS NOT NULL"
  in
  assert (Option.get finish.completion).stage_completed;
  let* () = snapshot "regular-end.db" in
  let* no_op =
    run_command db ~season_id:1 ~snapshot_file:"regular-end.db"
      ~cancelled:(fun () ->
        failwith "A finished regular season must not sample cancellation")
      Db.To_regular_season_end
  in
  (match no_op with
  | Error (Db.Conflict _) -> ()
  | _ -> failwith "Expected a no-op conflict");
  let* () =
    assert_sql_int 0
      ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile = '"
      ^ fixture_key "regular-end.db"
      ^ "'")
  in
  let* standings = Db.standings ~conference:East db ~season_id:1 in
  let standings = engine_unwrap standings in
  assert_int 16 (List.length standings);
  assert (
    List.for_all
      (fun (row : Standings.standing) -> row.wins + row.losses = 82)
      standings);
  let* () =
    assert_sql_int regular_game_count
      "SELECT COUNT(*) FROM Game WHERE typeof(playedAt)='integer' AND \
       typeof(revealedAt)='integer' AND revealedAt>=playedAt"
  in
  let top = (List.hd standings).team.id in
  let* () =
    exec
      (Printf.sprintf
         "UPDATE Game SET revealedAt=NULL WHERE (homeTeamId=%d AND \
          homeScore>awayScore) OR (awayTeamId=%d AND awayScore>homeScore)"
         top top)
  in
  let* hidden = Db.standings ~conference:East db ~season_id:1 in
  let hidden = engine_unwrap hidden in
  assert ((List.hd hidden).team.id <> top);
  assert (
    List.exists
      (fun (row : Standings.standing) -> row.wins + row.losses < 82)
      hidden);
  let* () = in_phase "PLAY_IN" Db.prepare_play_in in
  let* seeds = Db.seeds db ~season_id:1 in
  List.iter
    (fun (row : Standings.standing) ->
      let seed =
        List.find
          (fun (seed : Db.Seed.t) -> seed.team_id = row.team.id)
          (engine_unwrap seeds)
      in
      assert (seed.conference_seed = Some row.rank))
    standings;
  let* () = in_phase "PLAY_IN" Db.prepare_play_in in
  let interrupt name command batches =
    let count = ref 0 in
    let* () = snapshot name in
    let* result =
      Db.run db ~season_id:1 ~snapshot_file:(fixture_key name)
        ~on_batch:(fun () -> incr count)
        ~cancelled:(fun () -> !count >= batches)
        command
    in
    let result = engine_unwrap result in
    assert (
      result.cancelled && not (Option.get result.completion).stage_completed);
    let* replay = run_command db ~season_id:1 ~snapshot_file:name command in
    assert (engine_unwrap replay = result);
    Lwt.return result
  in
  let* openers = interrupt "openers.db" Db.Finish_round 1 in
  assert_int 4 (List.length openers.game_ids);
  let* () =
    assert_sql_int 4
      "SELECT COUNT(*) FROM Game WHERE stage='PLAY_IN' AND status='FINAL'"
  in
  let* () =
    assert_sql_int 2
      "SELECT COUNT(*) FROM Game WHERE stage='PLAY_IN' AND status='SCHEDULED' \
       AND day=3"
  in
  let* play_in = run "play-in.db" Db.Finish_round in
  let* play_ids =
    ids db
      "SELECT id FROM Game WHERE stage='PLAY_IN' AND status='FINAL' ORDER BY \
       day,id"
  in
  assert (openers.game_ids @ play_in.game_ids = play_ids);
  assert_int 6 (List.length play_ids);
  assert (
    play_in.stage = Play_in && (Option.get play_in.completion).stage_completed);
  assert_int 168 play_in.through_day;
  let* () =
    assert_sql_int 6
      "SELECT count(*) FROM Game WHERE stage = 'PLAY_IN' AND status = 'FINAL' \
       AND revealedAt IS NULL"
  in
  let* () =
    temporary exec (fun () ->
        let* () =
          exec
            ("UPDATE Game SET revealedAt=" ^ Engine.Game_sql.now
           ^ " WHERE stage='PLAY_IN'")
        in
        assert_sql_int 6
          "SELECT COUNT(*) FROM Game WHERE stage='PLAY_IN' AND \
           typeof(playedAt)='integer' AND revealedAt>=playedAt")
  in
  let* () = in_phase "PLAY_IN" Db.prepare_play_in in
  let invalid prepare ?(verify = fun () -> Lwt.return_unit) statements =
    temporary exec (fun () ->
        let* () = Lwt_list.iter_s exec statements in
        let* () = verify () in
        let* prepared = prepare db ~season_id:1 in
        expect_conflict prepared;
        let* result =
          run_command db ~season_id:1 ~snapshot_file:"invalid" Db.Next_game
        in
        expect_conflict result;
        Lwt.return_unit)
  in
  let pending =
    "UPDATE Game SET \
     status='SCHEDULED',homeScore=NULL,awayScore=NULL,playedAt=NULL,revealedAt=NULL,overtimePeriods=0 \
     WHERE "
  in
  let unfinished =
    [ pending ^ "id=1"; "UPDATE SimSeason SET regularSeasonDay=0 WHERE id=1" ]
  in
  let* () =
    Lwt_list.iter_s
      (fun sql -> invalid Db.prepare_play_in [ sql ])
      (unfinished
      @ [
          "DELETE FROM Game WHERE playInSlot='E-7-8'";
          "UPDATE Game SET day=2 WHERE playInSlot='E-8-SEED'";
          "UPDATE SeasonTeam SET conferenceSeed=NULL WHERE seasonId=1 AND \
           conferenceSeed=1";
          "UPDATE Game SET revealedAt=1 WHERE playInSlot='E-8-SEED'";
        ])
  in
  let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
  let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
  let* () = assert_sql_int 8 "SELECT count(*) FROM PlayoffSeries" in
  let* () =
    assert_sql_int 0
      {|WITH winners AS (
    SELECT playInSlot,CASE WHEN homeScore>awayScore THEN homeTeamId ELSE awayTeamId END AS teamId
    FROM Game WHERE stage='PLAY_IN')
    SELECT COUNT(*) FROM SeasonTeam WHERE seasonId=1 AND playoffSeed IS NOT CASE
      WHEN conferenceSeed<=6 THEN conferenceSeed
      WHEN teamId IN (SELECT teamId FROM winners WHERE playInSlot IN ('E-7-8','W-7-8')) THEN 7
      WHEN teamId IN (SELECT teamId FROM winners WHERE playInSlot IN ('E-8-SEED','W-8-SEED')) THEN 8 END|}
  in
  let* () =
    assert_sql_int 4
      {|SELECT COUNT(*) FROM PlayoffSeries p JOIN Game g ON
      g.playInSlot=substr(p.slot,1,2)||CASE WHEN p.slot LIKE '%-2-7' THEN '7-8' ELSE '8-SEED' END
      WHERE (p.slot LIKE '%-2-7' OR p.slot LIKE '%-1-8') AND p.lowerSeedTeamId=CASE WHEN g.homeScore>g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END|}
  in
  let invalid_playoffs = invalid Db.prepare_playoffs in
  let* () =
    Lwt_list.iter_s
      (fun sql -> invalid_playoffs [ sql ])
      (unfinished
      @ [
          "UPDATE SeasonTeam SET playoffSeed=7 WHERE seasonId=1 AND \
           playoffSeed=8";
          pending ^ "playInSlot='E-8-SEED'";
          "UPDATE Game SET (homeScore,awayScore)=(awayScore,homeScore) WHERE \
           playInSlot='E-8-SEED'";
          "UPDATE Game SET day=100 WHERE seriesId=(SELECT id FROM \
           PlayoffSeries WHERE slot='E-1-8')";
          "DELETE FROM Game WHERE seriesId=(SELECT id FROM PlayoffSeries WHERE \
           slot='E-1-8')";
        ])
  in
  let* next = run "next.db" Db.Next_game in
  assert_int 1 (List.length next.game_ids);
  let* bracket = Db.bracket db ~season_id:1 in
  let bracket = engine_unwrap bracket in
  assert_int 8 (List.length bracket.series);
  let game =
    List.find
      (fun (game : Db.Bracket.game) -> List.mem game.id next.game_ids)
      bracket.games
  in
  assert (Option.is_some game.score && not game.revealed);
  let real_series = Option.get game.series_id in
  let* series = run "series.db" (Db.Finish_series real_series) in
  assert (List.length series.game_ids >= 3 && List.length series.game_ids <= 6);
  assert ((Option.get series.completion).completed_series_ids = [ real_series ]);
  let* earlier = run "earlier.db" Db.Next_game in
  assert_int (165 + 3 + 1) earlier.from_day;
  assert_int earlier.from_day earlier.through_day;
  assert (earlier.through_day < series.through_day);
  let* () =
    assert_sql_int series.through_day
      (Printf.sprintf
         {|SELECT simDay FROM LeagueTransaction WHERE id=%d AND simDay=json_extract("after",'$.day') AND json_extract("after",'$.throughDay')=169|}
         earlier.transaction_id)
  in
  let* () =
    assert_sql_int 1
      ("SELECT COUNT(*) FROM LeagueTransaction WHERE snapshotFile = '"
     ^ fixture_key "earlier.db" ^ "' AND notes = 'Simulated 1 game on day 169'"
      )
  in
  let* prior_ids =
    ids db "SELECT id FROM Game WHERE stage='PLAYOFFS' AND status='FINAL'"
  in
  let* round = run "round.db" Db.Finish_round in
  assert (List.length round.game_ids >= 27 && List.length round.game_ids <= 48);
  let* () =
    assert_sql_int 4
      "SELECT count(*) FROM PlayoffSeries WHERE round = 'CONFERENCE_SEMIFINALS'"
  in
  let* () =
    assert_sql_int 0
      "SELECT count(*) FROM Game g JOIN PlayoffSeries p ON p.id = g.seriesId \
       WHERE p.round = 'CONFERENCE_SEMIFINALS' AND g.status = 'FINAL'"
  in
  assert ((Option.get round.completion).completed_rounds = [ First_round ]);
  let* final_ids =
    ids db
      "SELECT id FROM Game WHERE stage='PLAYOFFS' AND status='FINAL' ORDER BY \
       day,id"
  in
  assert (
    round.game_ids
    = List.filter (fun id -> not (List.mem id prior_ids)) final_ids);
  let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
  let* () =
    Lwt_list.iter_s
      (fun slot ->
        invalid_playoffs
          ~verify:(fun () ->
            assert_sql_int 0
              ("SELECT COUNT(*) FROM PlayoffSeries WHERE slot='" ^ slot ^ "'"))
          [
            "DELETE FROM Game WHERE seriesId=(SELECT id FROM PlayoffSeries \
             WHERE slot='" ^ slot ^ "')";
            "DELETE FROM PlayoffSeries WHERE slot='" ^ slot ^ "'";
          ])
      [ "E-1-8"; "E-SF1" ]
  in
  let* () =
    Lwt_list.iter_s
      (fun sql -> invalid_playoffs [ sql ])
      [
        "DELETE FROM Game WHERE seriesGameNumber=2 AND seriesId=(SELECT id \
         FROM PlayoffSeries WHERE slot='E-1-8')";
        "UPDATE PlayoffSeries SET winnerTeamId=higherSeedTeamId WHERE \
         slot='E-SF1'";
        "UPDATE Game SET day=2 WHERE seriesId=(SELECT id FROM PlayoffSeries \
         WHERE slot='E-SF1')";
        "UPDATE Game SET revealedAt=1 WHERE seriesId=(SELECT id FROM \
         PlayoffSeries WHERE slot='E-1-8')";
      ]
  in
  let* semis = interrupt "semis" Db.Finish_playoffs 1 in
  assert_int 4 (List.length semis.game_ids);
  let* () =
    invalid_playoffs
      [
        "UPDATE Game SET revealedAt=1 WHERE seriesGameNumber=1 AND \
         seriesId=(SELECT id FROM PlayoffSeries WHERE slot='E-SF1')";
      ]
  in
  let* playoffs = run "playoffs.db" Db.Finish_playoffs in
  let* replay =
    run_command db ~season_id:1 ~snapshot_file:"playoffs.db" Db.Finish_playoffs
  in
  assert (engine_unwrap replay = playoffs);
  let* () = verify_game_seeds db in
  let* () =
    assert_sql_int 0
      "SELECT COUNT(*) FROM LeagueTransaction WHERE kind='SIM_RUN' AND \
       isPublic<>0"
  in
  let completion = Option.get playoffs.completion in
  assert (
    completion.stage_completed && completion.season_completed
    && completion.completed_rounds
       = [ Conference_semifinals; Conference_finals; Finals ]);
  let* champion =
    select_int "SELECT winnerTeamId FROM PlayoffSeries WHERE slot = 'FINALS'"
  in
  assert (completion.champion_team_id = Some champion);
  let* () = snapshot "postseason-end.db" in
  let* no_op =
    run_command db ~season_id:1 ~snapshot_file:"postseason-end.db"
      ~cancelled:(fun () ->
        failwith "A finished postseason must not sample cancellation")
      Db.Finish_round
  in
  (match no_op with
  | Error (Db.Conflict _) -> ()
  | _ -> failwith "Expected a no-op conflict");
  let* () =
    assert_sql_int 1
      "SELECT count(*) FROM SimSeason WHERE id = 1 AND phase = 'PLAYOFFS'"
  in
  let* seeds = Db.seeds db ~season_id:1 in
  assert_int 32 (List.length (engine_unwrap seeds));
  let* () =
    assert_sql_int 15
      "SELECT count(*) FROM PlayoffSeries WHERE winnerTeamId IS NOT NULL AND \
       revealedAt IS NULL"
  in
  let* () =
    assert_sql_int 0
      "SELECT count(*) FROM Game WHERE stage = 'PLAYOFFS' AND (status <> \
       'FINAL' OR revealedAt IS NOT NULL)"
  in
  let* () =
    assert_sql_int 0
      {|SELECT count(*) FROM Game g JOIN PlayoffSeries p ON p.id = g.seriesId
      WHERE CASE WHEN g.seriesGameNumber IN (1,2,5,7) THEN p.higherSeedTeamId ELSE p.lowerSeedTeamId END <> g.homeTeamId|}
  in
  let* () =
    assert_sql_int 0
      {|SELECT count(*) FROM (
      SELECT p.id, sum((CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END) = p.winnerTeamId) AS wins
      FROM PlayoffSeries p JOIN Game g ON g.seriesId = p.id GROUP BY p.id HAVING wins <> 4
    )|}
  in
  let* () =
    assert_sql_int 16
      "SELECT count(*) FROM SeasonTeam WHERE seasonId = 1 AND playoffSeed IS \
       NOT NULL"
  in
  let* () =
    assert_sql_int 0
      {|WITH sides AS (
      SELECT id, homeTeamId AS teamId, homeScore AS points, 5 * (homeScore - awayScore) AS pm, overtimePeriods FROM Game WHERE status = 'FINAL'
      UNION ALL
      SELECT id, awayTeamId, awayScore, 5 * (awayScore - homeScore), overtimePeriods FROM Game WHERE status = 'FINAL'
    ) SELECT COUNT(*) FROM (
      SELECT s.id, s.teamId
      FROM sides s LEFT JOIN BoxScoreLine b ON b.gameId = s.id AND b.teamId = s.teamId
      GROUP BY s.id, s.teamId
      HAVING COUNT(b.playerId) <> 12 OR SUM(b.isStarter) <> 5 OR
        SUM(b.minutes) <> 240 + 25 * s.overtimePeriods OR SUM(b.points) <> s.points OR SUM(b.plusMinus) <> s.pm
    )|}
  in
  let* () =
    assert_sql_int 0
      {|SELECT COUNT(*) FROM BoxScoreLine b JOIN Game g ON g.id = b.gameId
      WHERE b.teamId NOT IN (g.homeTeamId, g.awayTeamId) OR b.teamId<>(SELECT teamId FROM RosterSpot WHERE playerId=b.playerId)|}
  in
  assert_sql_int 0 "SELECT count(*) FROM pragma_foreign_key_check"

let lottery_persistence
    { db; exec; in_phase; run; select_int; assert_sql_int; _ } =
  let invalid statements =
    temporary exec (fun () ->
        let* () = Lwt_list.iter_s exec statements in
        let* result = Db.run_lottery_plan db ~season_id:2 in
        expect_conflict result;
        Lwt.return_unit)
  in
  let* () =
    invalid
      [
        "UPDATE SimSeason SET phase='COMPLETE' WHERE id=1";
        "UPDATE SimSeason SET phase='DRAFT_LOTTERY' WHERE id=2";
      ]
  in
  let* _ = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
  let* () =
    exec
      {|WITH strength AS (SELECT id, CASE abbreviation WHEN 'UTA' THEN -2 WHEN 'WAS' THEN -1 ELSE id END AS rating FROM Team)
    UPDATE Game SET status='FINAL',homeScore=100,awayScore=CASE WHEN
      (SELECT rating FROM strength WHERE id=homeTeamId)>(SELECT rating FROM strength WHERE id=awayTeamId) THEN 95 ELSE 105 END,revealedAt=1|}
  in
  let* () =
    exec
      "UPDATE SimSeason SET regularSeasonDay=164,tradeDeadlinePassed=1 WHERE \
       id=1"
  in
  let* () = in_phase "PLAY_IN" Db.prepare_play_in in
  let* _ = run "lottery-play-in" Db.Finish_round in
  let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
  let* _ = run "lottery-playoffs" Db.Finish_playoffs in
  let* () = exec "UPDATE SimSeason SET phase='COMPLETE' WHERE id=1" in
  let* early = Db.run_lottery_plan db ~season_id:2 in
  expect_conflict early;
  let* () =
    assert_sql_int 0
      "SELECT COUNT(*) FROM SimSeason WHERE lotterySeed IS NOT NULL"
  in
  let* () =
    assert_sql_int 0
      "SELECT COUNT(*) FROM SeasonTeam WHERE lotteryOrder IS NOT NULL OR \
       lotteryWeight IS NOT NULL"
  in
  let* () = exec "UPDATE SimSeason SET phase = 'DRAFT_LOTTERY' WHERE id = 2" in
  let stray =
    "UPDATE SeasonTeam SET lotteryWeight=1 WHERE seasonId=2 AND teamId=(SELECT \
     teamId FROM SeasonTeam WHERE seasonId=1 AND playoffSeed=1 LIMIT 1)"
  in
  let* () = invalid [ stray ] in
  let* () = invalid [ "DELETE FROM Game WHERE id=1" ] in
  let* () =
    invalid
      [
        "UPDATE SeasonTeam SET conferenceSeed=11 WHERE seasonId=1 AND \
         conferenceSeed=10";
      ]
  in
  let* () =
    invalid
      [
        "UPDATE Game SET (homeScore,awayScore)=(awayScore,homeScore) WHERE \
         playInSlot='W-8-SEED'";
      ]
  in
  let* () =
    exec
      {|INSERT INTO DraftPick(draftYear, round, originalTeamId, ownerTeamId, status)
      SELECT 2027, 1, teamId, 1 + (teamId % 32), 'AVAILABLE'
      FROM SeasonTeam WHERE seasonId=1 AND teamId IN (SELECT id FROM Team WHERE abbreviation IN ('UTA','WAS'))|}
  in
  let* original =
    select_int
      "SELECT originalTeamId FROM DraftPick WHERE draftYear = 2027 ORDER BY \
       originalTeamId LIMIT 1"
  in
  let* owner =
    select_int
      "SELECT ownerTeamId FROM DraftPick WHERE draftYear = 2027 ORDER BY \
       originalTeamId LIMIT 1"
  in
  assert (owner <> original);
  let* preview = Db.preview_lottery db ~year:2027 in
  let preview = engine_unwrap preview in
  assert_int 16 (List.length preview);
  let* () =
    assert_sql_int 0
      "SELECT count(*) FROM SeasonTeam WHERE seasonId = 2 AND lotteryOrder IS \
       NOT NULL"
  in
  let* () = exec "BEGIN IMMEDIATE" in
  assert_int 0 (List.assoc "WAS" preview);
  assert_int 0 (List.assoc "UTA" preview);
  let* plan = Db.run_lottery_plan db ~season_id:2 in
  let plan = engine_unwrap plan in
  let picks = plan.picks in
  assert_int 16 (List.length picks);
  assert (
    List.exists
      (fun (pick : Lottery.lottery_pick) -> pick.team_id = original)
      picks);
  let* teams = Db.standings db ~season_id:1 in
  let teams = engine_unwrap teams in
  assert (
    plan.worst_first
    = List.rev_map (fun (row : Standings.standing) -> row.team.id) teams);
  let* eligible =
    ids db
      "SELECT teamId FROM SeasonTeam WHERE seasonId=1 AND playoffSeed IS NULL"
  in
  let order = List.map (fun (p : Lottery.lottery_pick) -> p.team_id) picks in
  let undrawn =
    List.filter
      (fun id -> List.mem id eligible && not (List.mem id (List.take 4 order)))
      plan.worst_first
  in
  let* uta = select_int "SELECT id FROM Team WHERE abbreviation='UTA'" in
  let expected =
    match undrawn with
    | a :: b :: rest when a = uta -> b :: a :: rest
    | rest -> rest
  in
  assert (List.drop 4 order = expected);
  let* () =
    assert_sql_int 2
      "SELECT COUNT(*) FROM SeasonTeam s JOIN Team t ON t.id=s.teamId JOIN \
       DraftPick d ON d.originalTeamId=s.teamId WHERE \
       d.ownerTeamId<>d.originalTeamId AND s.seasonId=2 AND s.lotteryWeight=0 \
       AND ((t.abbreviation='WAS' AND s.lotteryOrder>=2) OR \
       (t.abbreviation='UTA' AND s.lotteryOrder>=6))"
  in
  List.iter
    (fun (pick : Lottery.lottery_pick) ->
      let team =
        List.find
          (fun (row : Standings.standing) -> row.team.id = pick.team_id)
          teams
      in
      assert_int pick.weight (List.assoc team.team.abbr preview))
    picks;
  let* () = exec "COMMIT" in
  let* () =
    assert_sql_int 16
      "SELECT count(*) FROM SeasonTeam WHERE seasonId = 2 AND lotteryOrder IS \
       NOT NULL"
  in
  let* () = exec "UPDATE SimSeason SET lotteryRevealedCount = 4 WHERE id = 2" in
  let* () = exec "UPDATE SimSeason SET phase='DRAFT' WHERE id=2" in
  let* rerun = Db.run_lottery_plan db ~season_id:2 in
  assert (engine_unwrap rerun = plan);
  let* () = exec "UPDATE SimSeason SET phase='DRAFT_LOTTERY' WHERE id=2" in
  let* () = invalid [ stray ] in
  let* () = invalid [ "UPDATE SimSeason SET lotterySeed=0 WHERE id=2" ] in
  let* () =
    invalid
      [
        "UPDATE SeasonTeam SET lotteryOrder=NULL WHERE seasonId=2 AND \
         lotteryOrder=10";
        "UPDATE SeasonTeam SET lotteryOrder=10 WHERE seasonId=2 AND \
         lotteryOrder=11";
        "UPDATE SeasonTeam SET lotteryOrder=11 WHERE seasonId=2 AND \
         lotteryOrder IS NULL AND lotteryWeight IS NOT NULL";
      ]
  in
  let* () =
    assert_sql_int 4 "SELECT lotteryRevealedCount FROM SimSeason WHERE id = 2"
  in
  let* () =
    assert_sql_int owner
      "SELECT ownerTeamId FROM DraftPick WHERE draftYear = 2027 ORDER BY \
       originalTeamId LIMIT 1"
  in
  let* () = exec "BEGIN IMMEDIATE" in
  let* () =
    exec
      "UPDATE SeasonTeam SET lotteryOrder=NULL,lotteryWeight=NULL WHERE \
       seasonId=2 AND lotteryOrder=1"
  in
  let* () =
    exec
      (Printf.sprintf
         "UPDATE SeasonTeam SET lotteryOrder=1,lotteryWeight=%d WHERE \
          seasonId=2 AND teamId=(SELECT teamId FROM SeasonTeam WHERE \
          seasonId=1 AND playoffSeed=1 LIMIT 1)"
         (List.hd picks).weight)
  in
  let* () =
    assert_sql_int 16
      "SELECT COUNT(*) FROM SeasonTeam WHERE seasonId=2 AND lotteryOrder IS \
       NOT NULL"
  in
  let* () =
    assert_sql_int 1
      "SELECT COUNT(*) FROM SeasonTeam s JOIN SeasonTeam p ON \
       p.teamId=s.teamId WHERE s.seasonId=2 AND s.lotteryOrder IS NOT NULL AND \
       p.seasonId=1 AND p.playoffSeed IS NOT NULL"
  in
  let* wrong_pool = Db.run_lottery db ~season_id:2 in
  expect_conflict wrong_pool;
  let* () = exec "ROLLBACK" in
  let* () =
    exec
      "UPDATE SeasonTeam SET lotteryWeight = NULL WHERE seasonId = 2 AND \
       lotteryOrder = 1"
  in
  let* malformed = Db.run_lottery db ~season_id:2 in
  expect_conflict malformed;
  assert_sql_int 4 "SELECT lotteryRevealedCount FROM SimSeason WHERE id = 2"

let injury_seasons { db; exec; snapshot; assert_sql_int; _ } =
  let* () =
    exec {|UPDATE SimSeason SET phase = 'REGULAR_SEASON' WHERE id = 2|}
  in
  let* schedule = Db.prepare_regular_season db ~season_id:2 in
  ignore (engine_unwrap schedule);
  let* () =
    exec
      {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
      SELECT playerId, 1, 'Prior season injury', 40, 40
      FROM RosterSpot WHERE isStarter = 1 AND teamId =
        (SELECT homeTeamId FROM Game WHERE seasonId = 2 AND day = 1 ORDER BY id LIMIT 1)
      ORDER BY rotationOrder LIMIT 1|}
  in
  let* () = snapshot "second-season.db" in
  let* season_two =
    run_command db ~season_id:2 ~snapshot_file:"second-season.db" (Db.Days 1)
  in
  assert_int 8 (List.length (engine_unwrap season_two).game_ids);
  let* () =
    assert_sql_int 40
      "SELECT gamesRemaining FROM Injury WHERE description = 'Prior season \
       injury'"
  in
  let* () =
    assert_sql_int 1
      {|SELECT count(*) FROM BoxScoreLine b JOIN Game g ON g.id = b.gameId
      WHERE g.seasonId = 2 AND g.day = 1 AND b.minutes > 0
      AND b.playerId = (SELECT playerId FROM Injury WHERE description = 'Prior season injury')|}
  in
  let* () = snapshot "cancel-before-games.db" in
  let* early =
    run_command db ~season_id:2 ~snapshot_file:"cancel-before-games.db"
      ~cancelled:(fun () -> true)
      (Db.Days 1)
  in
  let early = engine_unwrap early in
  assert (early.cancelled && early.game_ids = [] && early.through_day = 1);
  assert_sql_int 2
    ("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile IN ('"
    ^ fixture_key "second-season.db"
    ^ "', '"
    ^ fixture_key "cancel-before-games.db"
    ^ "')")

let effective_contracts { db; exec; snapshot; assert_sql_int; _ } =
  let* () =
    Lwt_list.iter_s
      (fun (year, start_year, end_year, expected) ->
        assert (Contract.active ~year ~start_year ~end_year = expected);
        assert_sql_int (Bool.to_int expected)
          (Printf.sprintf
             "SELECT %s FROM (SELECT %d AS startSeasonYear,%s AS \
              endSeasonYear) c"
             (Contract.effective ~contract:"c" ~year:(string_of_int year))
             start_year
             (Option.fold ~none:"NULL" ~some:string_of_int end_year)))
      [
        (2026, 2027, None, false);
        (2027, 2027, Some 2028, true);
        (2028, 2027, Some 2028, true);
        (2029, 2027, Some 2028, false);
        (2027, 2027, Some 2027, true);
        (2028, 2027, None, true);
      ]
  in
  let* () = exec "UPDATE SimSeason SET phase='REGULAR_SEASON' WHERE id=2" in
  let* schedule = Db.prepare_regular_season db ~season_id:2 in
  ignore (engine_unwrap schedule);
  let* () =
    exec
      "UPDATE PlayerContract SET startSeasonYear=2028 WHERE playerId=(SELECT \
       homeTeamId*100+1 FROM Game WHERE day=1 ORDER BY id LIMIT 1)"
  in
  let* () =
    exec
      "UPDATE PlayerContract SET endSeasonYear=2026 WHERE playerId=(SELECT \
       homeTeamId*100+2 FROM Game WHERE day=1 ORDER BY id LIMIT 1)"
  in
  let* () =
    assert_sql_int 1
      "SELECT COUNT(*) FROM PlayerContract WHERE startSeasonYear=2028"
  in
  let* () =
    assert_sql_int 1
      "SELECT COUNT(*) FROM PlayerContract WHERE endSeasonYear=2026"
  in
  let* () = snapshot "active-contracts.db" in
  let* played =
    run_command db ~season_id:2 ~snapshot_file:"active-contracts.db" (Db.Days 1)
  in
  assert_int 8 (List.length (engine_unwrap played).game_ids);
  let* () =
    assert_sql_int 0
      {|SELECT COUNT(*) FROM BoxScoreLine b JOIN PlayerContract c ON c.playerId=b.playerId
        WHERE c.startSeasonYear>2027 OR c.endSeasonYear<2027|}
  in
  let* () =
    exec
      {|UPDATE PlayerContract SET startSeasonYear=2028,endSeasonYear=NULL WHERE playerId IN (
        SELECT r.playerId FROM RosterSpot r
        WHERE r.teamId=(SELECT homeTeamId FROM Game WHERE day=2 ORDER BY id LIMIT 1)
          AND r.rotationOrder>4)|}
  in
  let* result =
    run_command db ~season_id:2 ~snapshot_file:"short-lineup.db" (Db.Days 1)
  in
  (match result with
  | Error (Db.Invalid message)
    when String.ends_with ~suffix:"fewer than five healthy players" message ->
      ()
  | _ -> failwith "Expected inactive contracts to leave the lineup below five");
  assert_sql_int 0 "SELECT COUNT(*) FROM Game WHERE day=2 AND status='FINAL'"

let () =
  Printexc.record_backtrace true;
  let prisma = prisma_argument () in
  let scenarios =
    [
      ("SQLite modes", connection_modes);
      ("lineup inputs", fun _ -> lineup_inputs);
      ("atomic audit", fun _ -> atomic_audit);
      ("schedule and storage", fun _ -> schedule_and_store);
      ("snapshots and cancellation", snapshots_and_cancellation);
      ("idle days and stranded games", fun _ -> idle_and_stranded);
      ("season progression", fun _ -> season_progression);
      ("lottery persistence", fun _ -> lottery_persistence);
      ("injury season boundaries", fun _ -> injury_seasons);
      ("inactive contracts", fun _ -> effective_contracts);
    ]
  in
  let errors =
    List.filter_map
      (fun (name, test) ->
        match
          with_scratch (fun directory ->
              let path = Filename.concat directory "league.db" in
              fixture path prisma;
              Lwt_main.run (with_scenario directory path (test directory)))
        with
        | () -> None
        | exception exn ->
            let trace = Printexc.get_raw_backtrace () in
            Some
              (name ^ ": " ^ Printexc.to_string exn ^ "\n"
              ^ Printexc.raw_backtrace_to_string trace))
      scenarios
  in
  match errors with
  | [] -> print_endline "SQLite engine smoke passed"
  | _ -> failwith (String.concat "\n" errors)
