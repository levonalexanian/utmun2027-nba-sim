open Caqti_request.Infix
open Caqti_type
open Engine
open Test_db

let seed path prisma =
  let script = input_file prisma "seed/seed.mjs" in
  ignore (input_file prisma "seed/00_league.sql");
  ignore (input_file prisma "seed/opening-rosters.tsv");
  List.iter
    (fun name -> ignore (input_dir prisma ("seed/" ^ name)))
    [ "players"; "prospects"; "free-agents"; "draft-picks" ];
  let env =
    Unix.environment () |> Array.to_list
    |> List.filter (fun entry ->
        not (String.starts_with ~prefix:"DB_PATH=" entry))
    |> List.cons ("DB_PATH=" ^ path)
    |> Array.of_list
  in
  let pid =
    Unix.create_process_env "node"
      [| "node"; "--disable-warning=ExperimentalWarning"; script; "apply" |]
      env Unix.stdin Unix.stdout Unix.stderr
  in
  match snd (Unix.waitpid [] pid) with
  | Unix.WEXITED 0 -> ()
  | _ -> failwith "The real league seed loader failed"

let fill_expansion_rosters =
  {|
    WITH available AS (
      SELECT s.playerId, r.overall, p.slug,
        row_number() OVER (PARTITION BY s.teamId ORDER BY r.overall DESC, p.slug) AS teamRank
      FROM RosterSpot s
      JOIN PlayerRating r ON r.playerId = s.playerId
      JOIN Player p ON p.id = s.playerId
      WHERE s.rotationOrder > 8
    ), picks AS (
      SELECT playerId, row_number() OVER (ORDER BY overall DESC, slug) AS pick
      FROM available WHERE teamRank = 1
    )
    UPDATE RosterSpot
    SET teamId = (SELECT id FROM Team WHERE abbreviation = CASE WHEN picks.pick % 2 = 1 THEN 'SEA' ELSE 'LVJ' END),
      rotationOrder = (picks.pick + 1) / 2,
      isStarter = picks.pick <= 10
    FROM picks
    WHERE RosterSpot.playerId = picks.playerId AND picks.pick <= 24
  |}

let check label low high value =
  if not (low <= value && value <= high) then
    failwith (Printf.sprintf "%s %.3f outside %.3f–%.3f" label value low high)

let mean values =
  List.fold_left ( +. ) 0. values /. Float.of_int (List.length values)

let deviation values =
  let center = mean values in
  values |> List.map (fun value -> (value -. center) ** 2.) |> mean |> sqrt

let test path =
  with_db path (fun db ->
      let module Conn = (val db : Caqti_lwt.CONNECTION) in
      let query promise = Lwt.bind promise sql_result in
      let exec sql = query (Conn.exec ((unit ->. unit) sql) ()) in
      let* opening_sizes =
        query
          (Conn.collect_list
             ((unit ->* int)
                "SELECT COUNT(s.playerId) FROM Team t LEFT JOIN RosterSpot s \
                 ON s.teamId = t.id GROUP BY t.id ORDER BY t.isExpansion")
             ())
      in
      assert (opening_sizes = List.init 30 (fun _ -> 15) @ [ 0; 0 ]);
      let* () = exec fill_expansion_rosters in
      let* expansion_sizes =
        query
          (Conn.collect_list
             ((unit ->* int)
                {|SELECT COUNT(s.playerId) FROM Team t LEFT JOIN RosterSpot s ON s.teamId = t.id
            WHERE t.isExpansion GROUP BY t.id ORDER BY t.id|})
             ())
      in
      assert (expansion_sizes = [ 12; 12 ]);
      let* sources, unprotected =
        query
          (Conn.find
             ((unit ->! t2 int int)
                {|SELECT COUNT(DISTINCT o.teamId), COUNT(CASE WHEN o.rotationOrder > 8 THEN 1 END)
            FROM RosterSpot s JOIN Team t ON t.id = s.teamId
            LEFT JOIN OpeningRosterSpot o ON o.playerId = s.playerId
            WHERE t.isExpansion|})
             ())
      in
      assert_int 24 sources;
      assert_int 24 unprotected;
      let* season_id =
        query
          (Conn.find
             ((unit ->! int) "SELECT currentSeasonId FROM LeagueSettings")
             ())
      in
      let* schedule = Db.prepare_regular_season db ~season_id in
      assert_int 164 (engine_unwrap schedule);
      let* () =
        query
          (Conn.exec
             ((int ->. unit)
                "UPDATE SimSeason SET phase = 'REGULAR_SEASON' WHERE id = ?")
             season_id)
      in
      let snapshot_file = fixture_key "calibration.db" in
      let snapshot = Filename.concat (Filename.dirname path) snapshot_file in
      let* () =
        query (Conn.exec ((string ->. unit) "VACUUM INTO ?") snapshot)
      in
      let* result =
        Db.run db ~season_id ~snapshot_file Db.To_regular_season_end
      in
      let run = engine_unwrap result in
      assert_int regular_game_count (List.length run.game_ids);
      assert (Option.get run.completion).stage_completed;
      let sides =
        "WITH finals AS (SELECT * FROM Game g WHERE seasonId=? AND "
        ^ Engine__Game_sql.regular_final "g"
        ^ {|), sides AS (
          SELECT id AS gameId, homeTeamId AS teamId, homeScore AS points, homeScore>awayScore AS won FROM finals
          UNION ALL
          SELECT id,awayTeamId,awayScore,awayScore>homeScore FROM finals
        ) |}
      in
      let metric result sql =
        query (Conn.find ((int ->! result) (sides ^ sql)) season_id)
      in
      let* finals, expected, actual, missing =
        metric (t4 int int int int)
          {|, expected AS (SELECT gameId,teamId,playerId FROM sides JOIN RosterSpot USING(teamId))
          SELECT (SELECT COUNT(*) FROM finals), COUNT(*),
            (SELECT COUNT(*) FROM BoxScoreLine b JOIN finals f ON b.gameId=f.id), COUNT(*)-COUNT(b.playerId)
          FROM expected e LEFT JOIN BoxScoreLine b USING(gameId,teamId,playerId)|}
      in
      assert_int regular_game_count finals;
      assert_int expected actual;
      assert_int 0 missing;
      let* injuries, absences =
        metric (t2 int int)
          {|, appearances AS (
          SELECT b.playerId,b.gameId,LEAD(b.dnpReason) OVER (PARTITION BY b.playerId ORDER BY f.day) AS nextReason
          FROM BoxScoreLine b JOIN finals f ON f.id=b.gameId)
          SELECT COUNT(*),COUNT(CASE WHEN a.nextReason=i.description THEN 1 END)
          FROM Injury i JOIN appearances a USING(gameId,playerId)|}
      in
      assert_int run.injuries injuries;
      assert (injuries > 0 && absences > 0);
      let results =
        (int ->* t3 int int float)
          (sides
         ^ "SELECT COUNT(*),CAST(SUM(won) AS INTEGER),AVG(points) FROM sides \
            GROUP BY teamId")
      in
      let* teams = query (Conn.collect_list results season_id) in
      assert_int 32 (List.length teams);
      List.iter (fun (games, _, _) -> assert_int 82 games) teams;
      let wins = List.map (fun (_, wins, _) -> Float.of_int wins) teams
      and ppg = List.map (fun (_, _, ppg) -> ppg) teams in
      let* home_wins, score_band, strength_gap =
        metric (t3 float float float)
          {|, strength AS (
          SELECT s.teamId, NTILE(4) OVER (ORDER BY AVG(r.overall), s.teamId) AS quartile
          FROM RosterSpot s JOIN PlayerRating r ON r.playerId = s.playerId GROUP BY s.teamId
        )
        SELECT (SELECT AVG(homeScore>awayScore) FROM finals),AVG(points BETWEEN 95 AND 140),
          AVG(CASE WHEN quartile=4 THEN won END)-AVG(CASE WHEN quartile=1 THEN won END)
        FROM sides JOIN strength USING(teamId)|}
      in
      let* fg, threes, ft, share, fouls_out, max_fouls =
        metric
          (t6 float float float float float int)
          {|SELECT 1.0*SUM(fieldGoalsMade)/SUM(fieldGoalsAttempted),
          1.0*SUM(threesMade)/SUM(threesAttempted),
          1.0*SUM(freeThrowsMade)/SUM(freeThrowsAttempted),
          1.0*SUM(threesAttempted)/SUM(fieldGoalsAttempted),
          AVG(CASE WHEN minutes>0 THEN fouls=6 END), MAX(fouls)
          FROM BoxScoreLine b JOIN finals f ON f.id=b.gameId|}
      in
      let* overtime =
        metric float "SELECT AVG(overtimePeriods>0) FROM finals"
      in
      let* scoring, rebounding, blocks, assists, steals, turnovers =
        metric
          (t6 float float float float float float)
          {|, qualified AS (
          SELECT AVG(points) ppg, AVG(rebounds) rpg, AVG(blocks) bpg,
            AVG(assists) apg, AVG(steals) spg, AVG(turnovers) tpg
          FROM BoxScoreLine b JOIN finals f ON f.id=b.gameId WHERE b.minutes>0
          GROUP BY b.playerId HAVING COUNT(*)>=41
        ) SELECT MAX(ppg), MAX(rpg), MAX(bpg), MAX(apg), MAX(spg), MAX(tpg) FROM qualified|}
      in
      check "Assists leader APG" 4. 16. assists;
      check "Steals leader SPG" 1. 5. steals;
      check "Turnover leader TPG" 1. 7. turnovers;
      check "Team PPG mean" 107. 123. (mean ppg);
      check "Team PPG SD" 2. 10. (deviation ppg);
      check "FG%" 0.43 0.52 fg;
      check "3P%" 0.32 0.41 threes;
      check "FT%" 0.73 0.85 ft;
      check "3PA share" 0.33 0.49 share;
      check "Win SD" 7. 20. (deviation wins);
      check "Overtime share" 0.025 0.10 overtime;
      check "Scoring leader PPG" 20. 39. scoring;
      check "Rebounding leader RPG" 8. 19. rebounding;
      check "Blocks leader BPG" 1.5 5. blocks;
      check "Share of team scores from 95 to 140" 0.80 1. score_band;
      check "Home win share" 0.51 0.66 home_wins;
      check "Top minus bottom strength quartile win share" 0.10 0.65
        strength_gap;
      check "Foul-out share" 0.005 0.08 fouls_out;
      assert (max_fouls <= 6);
      Lwt.return_unit)

let () =
  let prisma = prisma_argument () in
  with_scratch (fun directory ->
      let path = Filename.concat directory "league.db" in
      migrate path prisma;
      seed path prisma;
      Lwt_main.run (test path));
  print_endline "Real-roster engine calibration passed"
