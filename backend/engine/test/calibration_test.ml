open Caqti_request.Infix
open Caqti_type
open Engine
open Test_db

let seed path prisma =
  let script = Filename.concat prisma "seed/seed.mjs" in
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
  Printf.printf "%s %.3f\n%!" label value;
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
      let* schedule = Db.prepare_regular_season db ~season_id:1 in
      assert_int 164 (engine_unwrap schedule);
      let* () =
        exec "UPDATE SimSeason SET phase = 'REGULAR_SEASON' WHERE id = 1"
      in
      let snapshot = Filename.concat (Filename.dirname path) "calibration.db" in
      let* () =
        query (Conn.exec ((string ->. unit) "VACUUM INTO ?") snapshot)
      in
      let* result =
        Db.run db ~season_id:1 ~snapshot_file:"calibration.db"
          Db.To_regular_season_end
      in
      let run = engine_unwrap result in
      assert_int 1312 (List.length run.game_ids);
      assert (Option.get run.completion).stage_completed;
      let results =
        (unit ->* t3 int int float)
          {|WITH finals AS (
            SELECT homeTeamId team, homeScore points, homeScore > awayScore won FROM Game WHERE stage = 'REGULAR_SEASON'
            UNION ALL
            SELECT awayTeamId, awayScore, awayScore > homeScore FROM Game WHERE stage = 'REGULAR_SEASON'
          )
          SELECT COUNT(*), CAST(SUM(won) AS INTEGER), AVG(points) FROM finals GROUP BY team|}
      in
      let* teams = query (Conn.collect_list results ()) in
      assert_int 32 (List.length teams);
      List.iter (fun (games, _, _) -> assert_int 82 games) teams;
      let wins =
        List.map (fun (_, wins, _) -> Float.of_int wins) teams
        |> List.sort Float.compare
      and ppg = List.map (fun (_, _, ppg) -> ppg) teams in
      let* fg, threes, ft, share, fouls_out =
        query
          (Conn.find
             ((unit ->! t5 float float float float int)
                {|SELECT 1.0 * SUM(fieldGoalsMade) / SUM(fieldGoalsAttempted),
              1.0 * SUM(threesMade) / SUM(threesAttempted),
              1.0 * SUM(freeThrowsMade) / SUM(freeThrowsAttempted),
              1.0 * SUM(threesAttempted) / SUM(fieldGoalsAttempted),
              CAST(SUM(fouls = 6) AS INTEGER)
            FROM BoxScoreLine b JOIN Game g ON g.id = b.gameId WHERE g.stage = 'REGULAR_SEASON'|})
             ())
      in
      let* overtime =
        query
          (Conn.find
             ((unit ->! float)
                "SELECT AVG(overtimePeriods > 0) FROM Game WHERE stage = \
                 'REGULAR_SEASON'")
             ())
      in
      let* scoring, rebounding, blocks =
        query
          (Conn.find
             ((unit ->! t3 float float float)
                {|WITH qualified AS (
            SELECT AVG(points) ppg, AVG(rebounds) rpg, AVG(blocks) bpg
            FROM BoxScoreLine b JOIN Game g ON g.id = b.gameId
            WHERE g.stage = 'REGULAR_SEASON' AND b.minutes > 0
            GROUP BY b.playerId HAVING COUNT(*) >= 41
          ) SELECT MAX(ppg), MAX(rpg), MAX(bpg) FROM qualified|})
             ())
      in
      check "Team PPG mean" 110. 118. (mean ppg);
      check "Team PPG SD" 4. 6. (deviation ppg);
      check "FG%" 0.46 0.48 fg;
      check "3P%" 0.35 0.37 threes;
      check "FT%" 0.77 0.80 ft;
      check "3PA share" 0.38 0.42 share;
      check "Top wins" 60. 68. (List.hd (List.rev wins));
      check "Bottom wins" 15. 25. (List.hd wins);
      check "Win SD" 11. 13. (deviation wins);
      check "Overtime share" 0.045 0.075 overtime;
      check "Scoring leader PPG" 26. 33. scoring;
      check "Rebounding leader RPG" 11. 16. rebounding;
      check "Blocks leader BPG" 2. 4.5 blocks;
      assert (fouls_out > 0);
      Lwt.return_unit)

let () =
  let prisma = find_prisma (Sys.getcwd ()) in
  with_scratch (fun directory ->
      let path = Filename.concat directory "league.db" in
      migrate path prisma;
      seed path prisma;
      Lwt_main.run (test path))
