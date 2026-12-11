open Engine
open Caqti_request.Infix
open Caqti_type

let ( let* ) = Lwt.bind

let engine_unwrap = function
  | Ok value -> value
  | Error error -> failwith (Db.error_message error)

let sql_result result = Caqti_lwt.or_fail result

let assert_int expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "Expected %d, got %d" expected actual)

let rec find_prisma dir =
  let path = Filename.concat dir "prisma" in
  if Sys.file_exists (Filename.concat path "seed/00_league.sql") then path
  else
    let parent = Filename.dirname dir in
    if parent = dir then
      failwith "Could not locate the repository's Prisma migrations"
    else find_prisma parent

let connection path = Caqti_lwt_unix.connect (Uri.of_string ("sqlite3:" ^ path))

let sqlite_exec db sql =
  match Sqlite3.exec db sql with
  | Sqlite3.Rc.OK -> ()
  | _ -> failwith (Sqlite3.errmsg db)

let scratch () =
  let dir = Filename.temp_file ~temp_dir:"/tmp" "nba-engine-test-" ".scratch" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  dir

let fixture db_path prisma =
  let migrations_dir = Filename.concat prisma "migrations" in
  ignore (Migrate.run ~db_path ~migrations_dir);
  let db = Sqlite3.db_open db_path in
  Fun.protect
    ~finally:(fun () -> assert (Sqlite3.db_close db))
    (fun () ->
      let league =
        In_channel.with_open_text
          (Filename.concat prisma "seed/00_league.sql")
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

let with_db path f =
  let* opened = connection path in
  let* db = sql_result opened in
  let module Conn = (val db : Caqti_lwt.CONNECTION) in
  Lwt.finalize (fun () -> f db) Conn.disconnect

let test directory path =
  with_db path (fun db ->
      let module Conn = (val db : Caqti_lwt.CONNECTION) in
      let exec sql =
        let* result = Conn.exec ((unit ->. unit) sql) () in
        sql_result result
      in
      let count sql =
        let* result = Conn.find ((unit ->! int) sql) () in
        sql_result result
      in
      let in_phase phase prepare =
        let* () = exec "BEGIN IMMEDIATE" in
        let* result = prepare db ~season_id:1 in
        let value = engine_unwrap result in
        let* set_phase =
          Conn.exec
            ((string ->. unit) "UPDATE SimSeason SET phase = ? WHERE id = 1")
            phase
        in
        let* () = sql_result set_phase in
        let* () = exec "COMMIT" in
        Lwt.return value
      in
      let snapshot key =
        let path = Filename.concat directory key in
        let* result = Conn.exec ((string ->. unit) "VACUUM INTO ?") path in
        sql_result result
      in
      let run ?cancelled snapshot_file command =
        let* () = snapshot snapshot_file in
        let* result =
          Db.run db ~season_id:1 ~snapshot_file ?cancelled command
        in
        Lwt.return (engine_unwrap result)
      in
      let assert_count expected sql =
        let* actual = count sql in
        assert_int expected actual;
        Lwt.return_unit
      in
      let* () = exec "PRAGMA foreign_keys = ON" in
      let* last = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
      assert_int 164 last;
      let* () = assert_count 1312 "SELECT COUNT(*) FROM Game" in
      let* original_seed = count "SELECT seed FROM Game WHERE id = 1312" in
      let* () = exec "UPDATE Game SET day = 165 WHERE id = 1312" in
      let* rescheduled = in_phase "REGULAR_SEASON" Db.prepare_regular_season in
      assert_int 165 rescheduled;
      let* () =
        assert_count original_seed "SELECT seed FROM Game WHERE id = 1312"
      in
      let* () =
        assert_count 1 "SELECT count(*) FROM Game WHERE id = 1312 AND day = 165"
      in
      let* () =
        exec
          "DELETE FROM RosterSpot WHERE teamId = (SELECT homeTeamId FROM Game \
           WHERE id = 2)"
      in
      let* () = snapshot "failed.db" in
      let* failure =
        Db.run db ~season_id:1 ~snapshot_file:"failed.db" (Db.Days 1)
      in
      (match failure with
      | Error (Db.Invalid message) ->
          assert (
            String.ends_with ~suffix:"has fewer than five healthy players"
              message)
      | _ -> failwith "An invalid rotation should roll back the entire run");
      let* () =
        assert_count 0 "SELECT count(*) FROM Game WHERE status = 'FINAL'"
      in
      let* () = assert_count 0 "SELECT count(*) FROM BoxScoreLine" in
      let* () = assert_count 0 "SELECT count(*) FROM Injury" in
      let* () =
        assert_count 0
          "SELECT count(*) FROM LeagueTransaction WHERE kind = 'SIM_RUN'"
      in
      let* () =
        exec
          {|INSERT INTO RosterSpot(playerId, teamId, rotationOrder, isStarter)
          SELECT id, id / 100, id % 100, id % 100 <= 5 FROM Player
          WHERE id / 100 = (SELECT homeTeamId FROM Game WHERE id = 2)|}
      in
      let* () =
        exec
          {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
          SELECT awayTeamId * 100 + 1, 1, 'Fixture injury', 1, 1 FROM Game WHERE id = 1|}
      in
      let* () =
        exec
          {|INSERT INTO Injury(playerId, seasonId, description, gamesOut, gamesRemaining)
          SELECT homeTeamId * 100 + 1, 1, 'Fixture injury before trade', 1, 1 FROM Game WHERE id = 9|}
      in
      let* () =
        exec
          {|UPDATE RosterSpot SET teamId = (SELECT homeTeamId FROM Game WHERE id = 1), rotationOrder = NULL
          WHERE playerId = (SELECT homeTeamId * 100 + 1 FROM Game WHERE id = 9)|}
      in
      let checks = ref 0 in
      let cancelled () =
        incr checks;
        !checks > 1
      in
      let* first = run ~cancelled "first.db" (Db.Days 7) in
      assert first.cancelled;
      assert_int 0 first.from_day;
      assert_int 1 first.through_day;
      assert_int 8 (List.length first.game_ids);
      let* replay =
        Db.run db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 7)
      in
      assert (engine_unwrap replay = first);
      let* wrong_command =
        Db.run db ~season_id:1 ~snapshot_file:"first.db" (Db.Days 1)
      in
      assert (Result.is_error wrong_command);
      let* () =
        assert_count 1
          "SELECT count(*) FROM LeagueTransaction WHERE kind = 'SIM_RUN'"
      in
      let* () =
        assert_count 2
          "SELECT count(*) FROM Injury WHERE description LIKE 'Fixture \
           injury%' AND gamesRemaining = 0"
      in
      let* () =
        assert_count 2
          "SELECT count(*) FROM BoxScoreLine WHERE dnpReason LIKE 'Fixture \
           injury%' AND minutes = 0"
      in
      let* () =
        assert_count 8 "SELECT count(*) FROM Game WHERE revealedAt IS NOT NULL"
      in
      let* () =
        with_db (Filename.concat directory "first.db")
          (fun (module Snapshot : Caqti_lwt.CONNECTION) ->
            let* before =
              Snapshot.find
                ((unit ->! int)
                   "SELECT COUNT(*) FROM Game WHERE status = 'FINAL'")
                ()
            in
            let* before = sql_result before in
            assert_int 0 before;
            Lwt.return_unit)
      in
      let* dated = run "date.db" (Db.Through_date "2026-10-22") in
      assert_int 3 dated.through_day;
      let* finish = run "regular.db" Db.To_trade_deadline in
      assert_int 165 finish.through_day;
      assert_int 1288 (List.length finish.game_ids);
      let* () =
        assert_count 1 "SELECT tradeDeadlinePassed FROM SimSeason WHERE id = 1"
      in
      let* () =
        assert_count 1312
          "SELECT count(*) FROM Game WHERE revealedAt IS NOT NULL"
      in
      let* completed = run "regular-end.db" Db.To_regular_season_end in
      assert_int 165 completed.from_day;
      assert_int 165 completed.through_day;
      assert (completed.game_ids = []);
      let* () =
        assert_count 0
          {|SELECT count(*) FROM (
            SELECT g.id, b.teamId, sum(b.minutes) actual_minutes, sum(b.points) actual_points, sum(b.plusMinus) actual_pm
            FROM Game g JOIN BoxScoreLine b ON b.gameId = g.id
            GROUP BY g.id, b.teamId
            HAVING actual_minutes <> 240 + 25 * g.overtimePeriods OR
              actual_points <> CASE WHEN g.homeTeamId = b.teamId THEN g.homeScore ELSE g.awayScore END OR
              actual_pm <> 5 * (g.homeScore - g.awayScore) * CASE WHEN g.homeTeamId = b.teamId THEN 1 ELSE -1 END
          )|}
      in
      let* () = in_phase "PLAY_IN" Db.prepare_play_in in
      let* () = in_phase "PLAY_IN" Db.prepare_play_in in
      let* play_in = run "play-in.db" Db.Finish_round in
      assert_int 6 (List.length play_in.game_ids);
      assert_int 168 play_in.through_day;
      let* () =
        assert_count 6
          "SELECT count(*) FROM Game WHERE stage = 'PLAY_IN' AND status = \
           'FINAL' AND revealedAt IS NULL"
      in
      let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
      let* () = in_phase "PLAYOFFS" Db.prepare_playoffs in
      let* () = assert_count 8 "SELECT count(*) FROM PlayoffSeries" in
      let* next = run "next.db" Db.Next_game in
      assert_int 1 (List.length next.game_ids);
      let* real_series =
        count
          "SELECT seriesId FROM Game WHERE stage = 'PLAYOFFS' AND status = \
           'FINAL'"
      in
      let* series = run "series.db" (Db.Finish_series real_series) in
      assert (
        List.length series.game_ids >= 3 && List.length series.game_ids <= 6);
      let* round = run "round.db" Db.Finish_round in
      assert (
        List.length round.game_ids >= 28 && List.length round.game_ids <= 49);
      let* () =
        assert_count 4
          "SELECT count(*) FROM PlayoffSeries WHERE round = \
           'CONFERENCE_SEMIFINALS'"
      in
      let* () =
        assert_count 0
          "SELECT count(*) FROM Game g JOIN PlayoffSeries p ON p.id = \
           g.seriesId WHERE p.round = 'CONFERENCE_SEMIFINALS' AND g.status = \
           'FINAL'"
      in
      let* _ = run "playoffs.db" Db.Finish_playoffs in
      let* () =
        assert_count 15
          "SELECT count(*) FROM PlayoffSeries WHERE winnerTeamId IS NOT NULL \
           AND revealedAt IS NULL"
      in
      let* () =
        assert_count 0
          "SELECT count(*) FROM Game WHERE stage = 'PLAYOFFS' AND (status <> \
           'FINAL' OR revealedAt IS NOT NULL)"
      in
      let* () =
        assert_count 0
          {|SELECT count(*) FROM Game g JOIN PlayoffSeries p ON p.id = g.seriesId
          WHERE CASE WHEN g.seriesGameNumber IN (1,2,5,7) THEN p.higherSeedTeamId ELSE p.lowerSeedTeamId END <> g.homeTeamId|}
      in
      let* () =
        assert_count 0
          {|SELECT count(*) FROM (
          SELECT p.id, sum((CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END) = p.winnerTeamId) AS wins
          FROM PlayoffSeries p JOIN Game g ON g.seriesId = p.id GROUP BY p.id HAVING wins <> 4
        )|}
      in
      let* () =
        assert_count 16
          "SELECT count(*) FROM SeasonTeam WHERE seasonId = 1 AND playoffSeed \
           IS NOT NULL"
      in
      let* () = exec "UPDATE SimSeason SET phase = 'COMPLETE' WHERE id = 1" in
      let* () =
        exec "UPDATE SimSeason SET phase = 'DRAFT_LOTTERY' WHERE id = 2"
      in
      let* () = exec "BEGIN IMMEDIATE" in
      let* picks = Db.run_lottery db ~season_id:2 in
      let picks = engine_unwrap picks in
      assert_int 16 (List.length picks);
      let* () = exec "COMMIT" in
      let* () =
        assert_count 16
          "SELECT count(*) FROM SeasonTeam WHERE seasonId = 2 AND lotteryOrder \
           IS NOT NULL"
      in
      let* () =
        exec "UPDATE SimSeason SET lotteryRevealedCount = 4 WHERE id = 2"
      in
      let* rerun = Db.run_lottery db ~season_id:2 in
      assert (engine_unwrap rerun = picks);
      let* () =
        assert_count 4 "SELECT lotteryRevealedCount FROM SimSeason WHERE id = 2"
      in
      let* () =
        assert_count 9
          "SELECT count(*) FROM LeagueTransaction WHERE kind = 'SIM_RUN' AND \
           snapshotFile IS NOT NULL"
      in
      let* () =
        assert_count 0 "SELECT count(*) FROM pragma_foreign_key_check"
      in
      Printf.printf
        "SQLite smoke passed: rollback on failure, snapshot replay, regular \
         season, play-in, playoffs, and lottery.\n";
      Lwt.return_unit)

let () =
  let prisma = find_prisma (Sys.getcwd ()) in
  let directory = scratch () in
  Fun.protect
    ~finally:(fun () ->
      Sys.readdir directory
      |> Array.iter (fun name -> Sys.remove (Filename.concat directory name));
      Unix.rmdir directory)
    (fun () ->
      let path = Filename.concat directory "league.db" in
      fixture path prisma;
      Lwt_main.run (test directory path))
