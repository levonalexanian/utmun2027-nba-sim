open Domain
open Domain.Game_types
open Domain.Standings_types
open Domain.Postseason_types

type connection = (module Caqti_lwt.CONNECTION)

type error =
  | Invalid of string
  | Conflict of string
  | Database of Caqti_error.t

let error_message = function
  | Invalid message | Conflict message -> message
  | Database error -> Caqti_error.show error

let ( let* ) = Lwt_result.bind
let ok = Lwt_result.return
let fail = Lwt_result.fail
let invalid message = fail (Invalid message)
let conflict message = fail (Conflict message)

let db_result result =
  Lwt.map
    (Result.map_error (fun error -> Database (error :> Caqti_error.t)))
    result

let exec (module Db : Caqti_lwt.CONNECTION) query data =
  db_result (Db.exec query data)

let find (module Db : Caqti_lwt.CONNECTION) query data =
  db_result (Db.find query data)

let find_opt (module Db : Caqti_lwt.CONNECTION) query data =
  db_result (Db.find_opt query data)

let collect (module Db : Caqti_lwt.CONNECTION) query data =
  db_result (Db.collect_list query data)

let rec iter f = function
  | [] -> ok ()
  | value :: rest ->
      let* () = f value in
      iter f rest

let pure = function Ok value -> ok value | Error message -> invalid message
let conference_sql = conference_name
let stage_sql = stage_name
let round_sql = round_name

let decode_sql names value =
  match decode names value with Some item -> item | None -> invalid_arg value

let conference_of_sql = decode_sql conference_names
let round_of_sql = decode_sql round_names

let position_of_sql = function
  | "PG" -> PG
  | "SG" -> SG
  | "SF" -> SF
  | "PF" -> PF
  | "C" -> C
  | value -> invalid_arg value

let focus_of_sql = function
  | "BALANCED" -> Balanced
  | "PERIMETER" -> Perimeter
  | "INTERIOR" -> Interior
  | value -> invalid_arg value

let development_of_sql = function
  | "BALANCED" -> General
  | "SHOOTING" -> Shooting
  | "PLAYMAKING" -> Playmaking
  | "DEFENSE" -> Defense
  | "REBOUNDING" -> Rebounding
  | value -> invalid_arg value

type season = {
  id : int;
  year : int;
  seed : int64;
  phase : Phase.t;
  regular_day : int;
  deadline : bool;
  lottery_seed : int64 option;
}

type game = {
  id : int;
  day : int;
  home : int;
  away : int;
  seed : int64;
  slot : string option;
  series_id : int option;
  number : int option;
  home_score : int option;
  away_score : int option;
  revealed : bool;
}

type series_row = {
  row_id : int;
  series : series;
  winner : int option;
  revealed : bool;
}

module Q = struct
  open Caqti_request.Infix
  open Caqti_type

  let foreign_keys = (unit ->! int) "PRAGMA foreign_keys"
  let savepoint = (unit ->. unit) "SAVEPOINT nba_engine"
  let release = (unit ->. unit) "RELEASE nba_engine"
  let rollback = (unit ->. unit) "ROLLBACK TO nba_engine"

  let season =
    (int ->? t6 int int64 string int bool (option int64))
      {|SELECT startYear, seed, phase, regularSeasonDay, tradeDeadlinePassed, lotterySeed
        FROM SimSeason WHERE id = ?|}

  let previous_season =
    (int ->? int) "SELECT id FROM SimSeason WHERE startYear = ?"

  let teams =
    (unit ->* t4 int string string string)
      "SELECT id, abbreviation, conference, division FROM Team ORDER BY \
       abbreviation"

  let stage_bounds =
    (t2 int string ->! t3 int int int)
      {|SELECT count(*), COALESCE(max(day), 0), COALESCE(max(CASE WHEN status = 'FINAL' THEN day END), 0)
        FROM Game WHERE seasonId = ? AND stage = ?|}

  let regular_pending =
    (int ->! int)
      "SELECT count(*) FROM Game WHERE seasonId = ? AND stage = \
       'REGULAR_SEASON' AND status = 'SCHEDULED'"

  let regular_matchups =
    (int ->* t3 int int int)
      {|SELECT homeTeamId, awayTeamId, COUNT(*) FROM Game
        WHERE seasonId = ? AND stage = 'REGULAR_SEASON'
        GROUP BY homeTeamId, awayTeamId|}

  let stranded_regular_days =
    (t2 int int ->* int)
      {|SELECT DISTINCT day FROM Game
        WHERE seasonId = ? AND stage = 'REGULAR_SEASON' AND status = 'SCHEDULED' AND day <= ?
        ORDER BY day|}

  let finals =
    (t2 int bool ->* t4 int int int int)
      ("SELECT homeTeamId,awayTeamId,homeScore,awayScore FROM Game g WHERE \
        seasonId=? AND " ^ Game_sql.regular_final "g"
     ^ " AND (NOT ? OR g.revealedAt IS NOT NULL) ORDER BY id")

  let playoff_base =
    (int ->! int)
      {|SELECT COALESCE(MAX(id),0) FROM Game WHERE seasonId=? AND stage<>'PLAYOFFS'|}

  let game =
    (t9 (option int) int string int int int int64 (option string)
       (t2 (option int) (option int))
    ->. unit)
      {|INSERT INTO Game (id, seasonId, stage, day, homeTeamId, awayTeamId, seed, playInSlot, seriesId, seriesGameNumber)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)|}

  let game_type =
    t9 int int int int int64 (option string) (option int) (option int)
      (t3 (option int) (option int) bool)

  let game_columns =
    "id, day, homeTeamId, awayTeamId, seed, playInSlot, seriesId, \
     seriesGameNumber, homeScore, awayScore, revealedAt IS NOT NULL"

  let games =
    (t2 int string ->* game_type)
      ("SELECT " ^ game_columns
     ^ " FROM Game WHERE seasonId = ? AND stage = ? ORDER BY day, id")

  let pending_days =
    (t3 int int int ->* game_type)
      ("SELECT " ^ game_columns
     ^ {| FROM Game WHERE seasonId = ? AND stage = 'REGULAR_SEASON' AND day > ? AND day <= ?
           AND status = 'SCHEDULED' ORDER BY day,id|}
      )

  let series_finals =
    (int ->* t4 int int int int)
      {|SELECT homeTeamId, awayTeamId, homeScore, awayScore FROM Game
        WHERE seriesId = ? AND status = 'FINAL'|}

  let finish_game =
    (t5 int int int bool int ->? int)
      (Printf.sprintf
         {|UPDATE Game SET status = 'FINAL', homeScore = ?, awayScore = ?, overtimePeriods = ?,
        playedAt = %s, revealedAt = CASE WHEN ? THEN %s END
        WHERE id = ? AND status = 'SCHEDULED' RETURNING id|}
         Game_sql.now Game_sql.now)

  let advance_regular =
    (t3 int bool int ->. unit)
      "UPDATE SimSeason SET regularSeasonDay = ?, tradeDeadlinePassed = ? \
       WHERE id = ?"

  let conference_seed =
    (t3 int int int ->. unit)
      {|INSERT INTO SeasonTeam (seasonId, teamId, conferenceSeed) VALUES (?, ?, ?)
        ON CONFLICT (seasonId, teamId) DO UPDATE SET conferenceSeed = excluded.conferenceSeed|}

  let playoff_seed =
    (t3 int int int ->. unit)
      "UPDATE SeasonTeam SET playoffSeed = ? WHERE seasonId = ? AND teamId = ?"

  let seeds =
    (int ->* t3 int (option int) (option int))
      "SELECT teamId, conferenceSeed, playoffSeed FROM SeasonTeam WHERE \
       seasonId = ? ORDER BY teamId"

  let insert_series =
    (t6 int string (option string) string int int ->! int)
      {|INSERT INTO PlayoffSeries (seasonId, round, conference, slot, higherSeedTeamId, lowerSeedTeamId)
        VALUES (?, ?, ?, ?, ?, ?) RETURNING id|}

  let series =
    (int ->* t8 int string (option string) string int int (option int) bool)
      {|SELECT id, round, conference, slot, higherSeedTeamId, lowerSeedTeamId, winnerTeamId, revealedAt IS NOT NULL
        FROM PlayoffSeries WHERE seasonId = ? ORDER BY id|}

  let win_series =
    (t2 int int ->. unit)
      "UPDATE PlayoffSeries SET winnerTeamId = ? WHERE id = ?"

  let tactics =
    (t2 int int ->! t9 int int string int string int int int bool)
      {|SELECT COALESCE(t.pace, 0), COALESCE(t.threePointEmphasis, 0),
          COALESCE(t.defensiveFocus, 'BALANCED'), COALESCE(t.loadManagement, 0),
          COALESCE(t.developmentPlan, 'BALANCED'), COALESCE(coach.quality, 5),
          COALESCE(dev.quality, 5), COALESCE(nutrition.quality, 5),
          EXISTS (SELECT 1 FROM DraftPick d WHERE d.ownerTeamId = team.id AND d.draftYear = ?
            AND d.status = 'USED' AND d.moraleBoost = 1)
        FROM Team team
        LEFT JOIN TeamTactics t ON t.teamId = team.id
        LEFT JOIN TeamStaff coach ON coach.teamId = team.id AND coach.role = 'HEAD_COACH'
        LEFT JOIN TeamStaff dev ON dev.teamId = team.id AND dev.role = 'DEVELOPMENT'
        LEFT JOIN TeamStaff nutrition ON nutrition.teamId = team.id AND nutrition.role = 'NUTRITION'
        WHERE team.id = ?|}

  let rating_columns =
    {|COALESCE(r.offense, 60), COALESCE(r.defense, 65), COALESCE(r.shooting, 61),
      COALESCE(r.playmaking, 60), COALESCE(r.rebounding, 60), COALESCE(r.durability, 70),
      COALESCE(r.overall, 62)|}

  let rating_type = t7 int int int int int int int

  let ratings =
    (unit ->* rating_type)
      ("SELECT " ^ rating_columns
     ^ {| FROM RosterSpot s LEFT JOIN PlayerRating r ON r.playerId = s.playerId
            ORDER BY s.playerId|}
      )

  let recent_games =
    List.map
      (fun (stage, name) ->
        let offset =
          Game_sql.stage_offset
            ~stage:("'" ^ name ^ "'")
            ~regular_length:"p.regular_length"
            ~play_in_length:"p.play_in_length"
        in
        Printf.sprintf
          {|SELECT g.id FROM params p CROSS JOIN Game g
          WHERE g.seasonId=p.season_id AND g.stage='%s' AND g.status='FINAL'
          AND g.day BETWEEN p.calendar_day-2-(%s) AND p.calendar_day-1-(%s)|}
          (stage_sql stage) offset offset)
      stage_names
    |> String.concat " UNION ALL "

  let roster =
    (t5 int int int int int
    ->* t7 int string (option int) bool (option int) rating_type
          (t2 (option string) int))
      ({|WITH params AS (SELECT ? AS season_id, ? AS regular_length, ? AS play_in_length,
                ? AS calendar_day, ? AS team_id)
        SELECT spot.playerId, p.position, spot.rotationOrder, spot.isStarter, spot.targetMinutes, |}
     ^ rating_columns
     ^ {| ,
          (SELECT i.description FROM Injury i
            WHERE i.playerId = spot.playerId AND i.seasonId = params.season_id AND i.gamesRemaining > 0
            ORDER BY i.gamesRemaining DESC, i.id DESC LIMIT 1),
          COALESCE((SELECT CAST(SUM(b.minutes) AS INTEGER) FROM BoxScoreLine b
            WHERE b.playerId = spot.playerId AND b.gameId IN (|}
     ^ recent_games
     ^ {|)), 0)
        FROM params JOIN RosterSpot spot ON spot.teamId = params.team_id
        JOIN SimSeason season ON season.id=params.season_id
        JOIN PlayerContract contract ON contract.playerId=spot.playerId AND |}
      ^ Contract.effective ~contract:"contract" ~year:"season.startYear"
      ^ {| JOIN Player p ON p.id = spot.playerId
        LEFT JOIN PlayerRating r ON r.playerId = spot.playerId
        ORDER BY spot.playerId|}
      )

  let box_batches =
    Array.init 32 (fun i ->
        let count = i + 1 in
        lazy ((Box_fields.parameters count ->. unit) (Box_fields.insert count)))

  let decrement_injury =
    (t2 int int ->. unit)
      "UPDATE Injury SET gamesRemaining = gamesRemaining - 1 WHERE playerId = \
       ? AND seasonId = ? AND gamesRemaining > 0"

  let insert_injury =
    (t6 int int int string int int ->. unit)
      "INSERT INTO Injury (playerId, seasonId, gameId, description, gamesOut, \
       gamesRemaining) VALUES (?, ?, ?, ?, ?, ?)"

  let lottery =
    (int ->* t3 int (option int) (option int))
      {|SELECT teamId, lotteryOrder, lotteryWeight FROM SeasonTeam
        WHERE seasonId = ? AND (lotteryOrder IS NOT NULL OR lotteryWeight IS NOT NULL) ORDER BY lotteryOrder|}

  let update_lottery =
    (t4 int int int int ->. unit)
      {|INSERT INTO SeasonTeam (seasonId, teamId, lotteryOrder, lotteryWeight) VALUES (?, ?, ?, ?)
        ON CONFLICT (seasonId, teamId) DO UPDATE
        SET lotteryOrder = excluded.lotteryOrder, lotteryWeight = excluded.lotteryWeight|}

  let mark_lottery =
    (t2 int64 int ->. unit)
      "UPDATE SimSeason SET lotterySeed = ?, lotteryRevealedCount = 0 WHERE id \
       = ?"

  let audit_by_snapshot =
    (t2 string string
    ->? t6 int int string (option string) (option string) (option int))
      {|SELECT id, seasonId, kind, CAST("before" AS TEXT), CAST("after" AS TEXT), rolledBackById
        FROM LeagueTransaction WHERE snapshotFile = ? OR
        (kind='SIM_RUN' AND snapshotFile IS NULL AND
          CASE WHEN json_valid("before") THEN json_extract("before",'$.snapshotDigest') END = ?)|}

  let audit =
    (t2
       (t9 int string string (option string) (option string) int bool
          (option string) (option string))
       (t6 (option int) (option int) (option int) (option int) (option int)
          (option int))
    ->! int)
      ({|INSERT INTO LeagueTransaction
        (seasonId,kind,notes,"before","after",simDay,isPublic,actorNote,snapshotFile,
         playerId,tradeId,draftPickId,freeAgentBidId,expansionPickId,revertsId,createdAt)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,|}
     ^ Game_sql.now ^ ") RETURNING id")

  let audit_team =
    (t2 int int ->. unit)
      "INSERT INTO LeagueTransactionTeam (transactionId, teamId) VALUES (?, ?)"
end

type audit_entry = {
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

exception Transaction_cleanup_failed of string

let () =
  Printexc.register_printer (function
    | Transaction_cleanup_failed message -> Some message
    | _ -> None)

let attempt_cleanup f =
  Lwt.catch
    (fun () -> Lwt.map (Result.map_error error_message) (f ()))
    (fun exn -> Lwt.return (Error (Printexc.to_string exn)))

let transaction ((module Db : Caqti_lwt.CONNECTION) as db) action =
  let* enabled = find db Q.foreign_keys () in
  if enabled <> 1 then
    Lwt.fail_with
      "The simulation connection must enable SQLite foreign keys before \
       starting a transaction"
  else
    let* () = exec db Q.savepoint () in
    let released = ref false in
    let original_error = ref "interrupted simulation" in
    Lwt.finalize
      (fun () ->
        Lwt.catch
          (fun () ->
            Lwt.bind
              (let* value = action () in
               let* () = exec db Q.release () in
               released := true;
               ok value)
              (fun result ->
                (match result with
                | Error error -> original_error := error_message error
                | Ok _ -> ());
                Lwt.return result))
          (fun exn ->
            original_error := Printexc.to_string exn;
            Lwt.fail exn))
      (fun () ->
        if !released then Lwt.return_unit
        else
          Lwt.bind
            (attempt_cleanup (fun () ->
                 let* () = exec db Q.rollback () in
                 exec db Q.release ()))
            (function
              | Ok () -> Lwt.return_unit
              | Error cleanup ->
                  Lwt.bind
                    (attempt_cleanup (fun () -> db_result (Db.rollback ())))
                    (fun recovery ->
                      let detail =
                        match recovery with
                        | Ok () -> "The outer transaction was rolled back."
                        | Error error -> "Full rollback also failed: " ^ error
                      in
                      let message =
                        Printf.sprintf
                          "Simulation savepoint cleanup failed: %s. Original \
                           failure: %s. %s"
                          cleanup !original_error detail
                      in
                      Lwt.fail (Transaction_cleanup_failed message))))

let write_audit db entry =
  transaction db (fun () ->
      let json = Option.map (fun value -> Yojson.Safe.to_string value) in
      let* audit_id =
        find db Q.audit
          ( ( entry.season_id,
              Audit_kind.to_string entry.kind,
              entry.summary,
              json entry.before,
              json entry.after,
              entry.sim_day,
              entry.public,
              entry.actor,
              entry.snapshot ),
            ( entry.player,
              entry.trade,
              entry.pick,
              entry.bid,
              entry.expansion,
              entry.reverts ) )
      in
      let* () =
        iter
          (fun team -> exec db Q.audit_team (audit_id, team))
          (List.sort_uniq Int.compare entry.teams)
      in
      ok audit_id)

let season db id =
  let* row = find_opt db Q.season id in
  match row with
  | Some (year, seed, phase, regular_day, deadline, lottery_seed) -> (
      match Phase.of_string phase with
      | Some phase ->
          ok { id; year; seed; phase; regular_day; deadline; lottery_seed }
      | None -> invalid ("Unknown season phase: " ^ phase))
  | None -> invalid "Unknown simulation season"

let teams db =
  let* rows = collect db Q.teams () in
  ok
    (List.map
       (fun (id, abbr, conference, division) ->
         ({ id; abbr; conference = conference_of_sql conference; division }
           : team))
       rows)

let stage_bounds db (season : season) stage =
  find db Q.stage_bounds (season.id, stage_sql stage)

let regular_finals db ?(revealed_only = false) (season : season) =
  let* scores = collect db Q.finals (season.id, revealed_only) in
  ok
    (List.map
       (fun (home_id, away_id, home_points, away_points) ->
         { home_id; away_id; home_points; away_points })
       scores)

let insert_game db (season : season) stage ~day ~home ~away ~seed ?slot ?series
    () =
  let series_id = Option.map fst series and number = Option.map snd series in
  (* Reserve every possible series game so gaps cannot signal a hidden clincher. *)
  let* game_id =
    match series with
    | None -> ok None
    | Some (id, number) ->
        let* base = find db Q.playoff_base season.id in
        let legacy_slots =
          List.fold_left
            (fun total (_, n) -> total + n)
            0 Postseason.round_series
        in
        ok
          (Some
             (base
             + ((legacy_slots + id - 1) * Postseason.series_games)
             + number))
  in
  exec db Q.game
    ( game_id,
      season.id,
      stage_sql stage,
      day,
      home,
      away,
      seed,
      slot,
      (series_id, number) )

let read_game
    ( id,
      day,
      home,
      away,
      seed,
      slot,
      series_id,
      number,
      (home_score, away_score, revealed) ) =
  {
    id;
    day;
    home;
    away;
    seed;
    slot;
    series_id;
    number;
    home_score;
    away_score;
    revealed;
  }

let games db (season : season) stage =
  let* rows = collect db Q.games (season.id, stage_sql stage) in
  ok (List.map read_game rows)

let pending_regular_days db (season : season) target =
  let* rows =
    collect db Q.pending_days (season.id, season.regular_day, target)
  in
  ok (List.map read_game rows)

let winner_of_score ~home ~away home_points away_points =
  if home_points > away_points then home
  else if away_points > home_points then away
  else failwith "A final game has tied scores"

let winner game =
  match (game.home_score, game.away_score) with
  | Some home, Some away ->
      Some (winner_of_score ~home:game.home ~away:game.away home away)
  | None, None -> None
  | _ -> failwith (Printf.sprintf "Game %d has only one score" game.id)

let list_series db (season : season) =
  let* rows = collect db Q.series season.id in
  ok
    (List.map
       (fun ( row_id,
              round,
              conference,
              slot,
              higher_id,
              lower_id,
              winner,
              revealed ) ->
         {
           row_id;
           series =
             {
               slot;
               round = round_of_sql round;
               conference = Option.map conference_of_sql conference;
               higher_id;
               lower_id;
             };
           winner;
           revealed;
         })
       rows)

let morale_days = 20

let tactics db (season : season) day team_id =
  let* ( pace,
         three_point_emphasis,
         focus,
         load_management,
         development,
         coaching,
         development_staff,
         nutrition,
         morale ) =
    find db Q.tactics (season.year, team_id)
  in
  ok
    {
      pace;
      three_point_emphasis;
      defensive_focus = focus_of_sql focus;
      load_management;
      development = development_of_sql development;
      coaching;
      development_staff;
      nutrition;
      morale =
        (if morale then
           clamp 0. 1. (float (morale_days + 1 - day) /. float morale_days)
         else 0.);
    }

let rating
    (offense, defense, shooting, playmaking, rebounding, durability, overall) =
  { offense; defense; shooting; playmaking; rebounding; durability; overall }

let calibration db =
  let* ratings = collect db Q.ratings () in
  ok (Basketball.calibrate (List.map rating ratings))

let lineup db (season : season) ~regular_length ~play_in_length ~calendar_day
    team_id =
  let* tactics = tactics db season calendar_day team_id in
  let* rows =
    collect db Q.roster
      (season.id, regular_length, play_in_length, calendar_day, team_id)
  in
  let players =
    List.map
      (fun ( player_id,
             position,
             rotation_order,
             starter,
             target_minutes,
             ratings,
             (injury, recent_minutes) ) ->
        {
          Player.player_id;
          position = position_of_sql position;
          rotation_order;
          starter;
          target_minutes;
          rating = rating ratings;
          injury;
          recent_minutes;
        })
      rows
  in
  ok { Lineup.team_id; players; tactics }

let rec write_boxes db game_id = function
  | [] -> ok ()
  | lines ->
      let count = min (Array.length Q.box_batches) (List.length lines) in
      let batch =
        List.take count lines
        |> List.map (fun line -> { Box_fields.game_id; line })
      in
      let* () = exec db (Lazy.force Q.box_batches.(count - 1)) batch in
      write_boxes db game_id (List.drop count lines)

let simulate db (season : season) stage ~calibration ~regular_length
    ~play_in_length (game : game) =
  let calendar_day =
    game.day + Game_sql.calendar_offset stage ~regular_length ~play_in_length
  in
  let load team_id =
    lineup db season ~regular_length ~play_in_length ~calendar_day team_id
  in
  let* home = load game.home in
  let* away = load game.away in
  let* result =
    pure
      (Basketball.simulate_game ~calibration ~seed:game.seed ~stage ~home ~away)
  in
  let* finalized =
    find_opt db Q.finish_game
      ( result.home_score,
        result.away_score,
        result.overtime_periods,
        stage = Regular_season,
        game.id )
  in
  let* () =
    match finalized with
    | Some _ -> ok ()
    | None -> conflict (Printf.sprintf "Game %d is no longer scheduled" game.id)
  in
  let* () = write_boxes db game.id result.box_scores in
  let* () =
    iter
      (fun (player : player) ->
        exec db Q.decrement_injury (player.player_id, season.id))
      (List.filter
         (fun (player : player) -> Option.is_some player.injury)
         (home.players @ away.players))
  in
  let* () =
    iter
      (fun (injury : injury) ->
        exec db Q.insert_injury
          ( injury.player_id,
            season.id,
            game.id,
            injury.description,
            injury.games_out,
            injury.games_out ))
      result.injuries
  in
  ok result
