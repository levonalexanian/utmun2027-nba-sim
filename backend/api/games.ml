open Db

let stages = [ "REGULAR_SEASON"; "PLAY_IN"; "PLAYOFFS" ]

let visible_series slot =
  "(p.round = 'FIRST_ROUND' OR 2 = (SELECT COUNT(*) FROM PlayoffSeries prior "
  ^ "WHERE prior.seasonId = p.seasonId AND prior.revealedAt IS NOT NULL AND \
     prior.slot IN (" ^ "CASE " ^ slot
  ^ " WHEN 'FINALS' THEN 'E-CF' ELSE substr(" ^ slot ^ ",1,2) || CASE substr("
  ^ slot
  ^ ",3) WHEN 'SF1' THEN '1-8' WHEN 'SF2' THEN '2-7' WHEN 'CF' THEN 'SF1' END \
     END, " ^ "CASE " ^ slot ^ " WHEN 'FINALS' THEN 'W-CF' ELSE substr(" ^ slot
  ^ ",1,2) || CASE substr(" ^ slot
  ^ ",3) WHEN 'SF1' THEN '4-5' WHEN 'SF2' THEN '3-6' WHEN 'CF' THEN 'SF2' END \
     END)))"

let visible =
  {sql|
    (g.stage = 'REGULAR_SEASON'
    OR (g.stage = 'PLAY_IN' AND (substr(g.playInSlot, 3) <> '8-SEED' OR 2 =
        (SELECT COUNT(*) FROM Game prior WHERE prior.seasonId = g.seasonId
           AND prior.revealedAt IS NOT NULL AND prior.playInSlot IN
           (substr(g.playInSlot, 1, 2) || '7-8', substr(g.playInSlot, 1, 2) || '9-10'))))
    OR (g.stage = 'PLAYOFFS' AND EXISTS (SELECT 1 FROM PlayoffSeries p WHERE p.id = g.seriesId AND
  |sql}
  ^ visible_series "p.slot"
  ^ {sql|
    ) AND (g.revealedAt IS NOT NULL OR g.seriesGameNumber =
      (SELECT COUNT(*) + 1 FROM Game prior WHERE prior.seriesId = g.seriesId AND prior.revealedAt IS NOT NULL)))
    )
  |sql}

let fields =
  [
    "id";
    "seasonYear";
    "stage";
    "day";
    "homeTeam";
    "awayTeam";
    "status";
    "homeScore";
    "awayScore";
    "overtimePeriods";
    "revealed";
    "playInSlot";
    "seriesId";
    "seriesGameNumber";
  ]

let game_day =
  {sql|g.day + CASE g.stage WHEN 'REGULAR_SEASON' THEN 0 ELSE
    COALESCE((SELECT MAX(day) FROM Game r WHERE r.seasonId = g.seasonId AND r.stage = 'REGULAR_SEASON'),0)
    + CASE WHEN g.stage='PLAYOFFS' THEN
        COALESCE((SELECT MAX(day) FROM Game p WHERE p.seasonId = g.seasonId AND p.stage = 'PLAY_IN'),0)
      ELSE 0 END END|sql}

let select =
  {sql|
    SELECT g.id, s.startYear AS seasonYear, g.stage, |sql} ^ game_day
  ^ {sql| AS day,
      h.abbreviation AS homeTeam, a.abbreviation AS awayTeam,
      CASE WHEN g.revealedAt IS NULL THEN 'SCHEDULED' ELSE g.status END AS status,
      CASE WHEN g.revealedAt IS NOT NULL THEN g.homeScore END AS homeScore,
      CASE WHEN g.revealedAt IS NOT NULL THEN g.awayScore END AS awayScore,
      CASE WHEN g.revealedAt IS NULL THEN 0 ELSE g.overtimePeriods END AS overtimePeriods,
      g.revealedAt IS NOT NULL AS revealed, g.playInSlot, g.seriesId, g.seriesGameNumber
    FROM Game g JOIN SimSeason s ON g.seasonId = s.id
    JOIN Team h ON g.homeTeamId = h.id JOIN Team a ON g.awayTeamId = a.id
  |sql}

let list db where args =
  rows ~booleans:[ "revealed" ] db fields
    (select ^ " WHERE " ^ visible ^ " AND " ^ where)
    args

let latest_day db season stage =
  scalar db
    ({sql|
      SELECT COALESCE(MAX(CASE WHEN g.revealedAt IS NOT NULL THEN |sql}
   ^ game_day ^ " END), MIN(" ^ game_day
   ^ {sql|)) AS value
      FROM Game g WHERE g.seasonId = ? AND (? IS NULL OR g.stage = ?) AND
    |sql}
   ^ visible)
    [ int season.League.id; option text stage; option text stage ]

let schedule db req =
  let season_year = Input.year req in
  let team = Input.query_team req in
  let day = Input.query req "day" (Input.parse_int ~max:10000 "day") in
  let stage = Input.query req "stage" (Input.choice "stage" stages) in
  let limit, offset = Input.page req in
  let* season = League.find_season db season_year in
  let* team_id =
    match team with
    | None -> Lwt.return_none
    | Some team -> Lwt.map Option.some (League.team_id db team)
  in
  let* day =
    match (day, team) with
    | None, None -> latest_day db season stage
    | _ -> Lwt.return (Json.option Json.int day)
  in
  let day_id = match day with `Int id -> Some id | _ -> None in
  let+ games =
    list db
      ({sql|
        g.seasonId = ? AND (? IS NULL OR |sql} ^ game_day
     ^ {sql| = ?)
        AND (? IS NULL OR g.homeTeamId = ? OR g.awayTeamId = ?)
        AND (? IS NULL OR g.stage = ?)
        ORDER BY day, g.id LIMIT ? OFFSET ?
      |sql}
      )
      [
        int season.id;
        option int day_id;
        option int day_id;
        option int team_id;
        option int team_id;
        option int team_id;
        option text stage;
        option text stage;
        int (limit + 1);
        int offset;
      ]
  in
  League.page
    [ ("seasonYear", Json.int season.year); ("day", day) ]
    "games" limit offset games

let counting =
  [
    "points";
    "rebounds";
    "offensiveRebounds";
    "defensiveRebounds";
    "assists";
    "steals";
    "blocks";
    "turnovers";
    "fouls";
    "fieldGoalsMade";
    "fieldGoalsAttempted";
    "threesMade";
    "threesAttempted";
    "freeThrowsMade";
    "freeThrowsAttempted";
  ]

let numeric = "minutes" :: counting

let line_fields =
  [ "playerSlug"; "playerName"; "isStarter"; "plusMinus"; "dnpReason" ]
  @ numeric

let box db game_id =
  let* games = list db "g.id = ?" [ int game_id ] in
  let game = single games in
  let revealed = League.boolean "revealed" game in
  let* lines =
    if revealed then
      rows ~booleans:[ "isStarter" ] db ("team" :: line_fields)
        {sql|
          SELECT b.*, p.slug AS playerSlug, p.name AS playerName, t.abbreviation AS team
          FROM BoxScoreLine b JOIN Player p ON b.playerId = p.id JOIN Team t ON b.teamId = t.id
          WHERE b.gameId = ? ORDER BY b.isStarter DESC, b.minutes DESC, p.name, p.id
        |sql}
        [ int game_id ]
    else Lwt.return []
  in
  let+ injuries =
    if revealed then
      rows db
        [ "playerSlug"; "playerName"; "description"; "gamesOut" ]
        "SELECT p.slug AS playerSlug, p.name AS playerName, i.description, \
         i.gamesOut FROM Injury i JOIN Player p ON p.id = i.playerId WHERE \
         i.gameId = ? ORDER BY i.id"
        [ int game_id ]
    else Lwt.return []
  in
  let box_score home =
    let team = League.string (if home then "homeTeam" else "awayTeam") game in
    let lines =
      List.filter (fun line -> League.string "team" line = team) lines
    in
    let totals =
      if lines = [] then Json.null
      else
        let sum key convert =
          List.fold_left
            (fun total line -> total +. convert (Json.get key line))
            0. lines
        in
        Json.obj
          (("minutes", Json.float (sum "minutes" Json.as_float))
          :: List.map
               (fun k -> (k, Json.int (int_of_float (sum k Json.as_float))))
               ("plusMinus" :: counting))
    in
    let lines =
      List.map
        (fun line -> Json.obj (List.remove_assoc "team" (Json.fields line)))
        lines
    in
    Json.obj
      [
        ("team", Json.string team);
        ("lines", Json.list lines);
        ("totals", totals);
      ]
  in
  Json.obj
    [
      ("game", game);
      ("home", box_score true);
      ("away", box_score false);
      ("injuries", Json.list injuries);
    ]

let playoffs db req =
  let* season = League.find_season db (Input.year req) in
  let* games =
    list db "g.seasonId = ? AND g.stage <> 'REGULAR_SEASON' ORDER BY day, g.id"
      [ int season.id ]
  in
  let* bracket = Engine_backend.bracket db ~season_id:season.id in
  let* seeds = Engine_backend.seeds db ~season_id:season.id in
  let+ teams = query db "SELECT json_array(id,abbreviation) FROM Team" [] in
  let teams =
    List.map
      (function
        | `List [ `Int id; `String team ] -> (id, team) | _ -> assert false)
      teams
  in
  let abbr id = List.assoc id teams in
  let playoff_seed id =
    List.find_map
      (fun (seed : Engine.Db.Seed.t) ->
        if seed.team_id = id then seed.playoff_seed else None)
      seeds
  in
  let game_series game = Json.get "seriesId" game in
  let played_for team (higher, lower) game =
    let won =
      match (Json.get "homeScore" game, Json.get "awayScore" game) with
      | `Int home, `Int away ->
          Some
            (League.string
               (if home > away then "homeTeam" else "awayTeam")
               game)
      | _ -> None
    in
    match won with
    | None -> (higher, lower)
    | Some winner when winner = team -> (higher + 1, lower)
    | Some _ -> (higher, lower + 1)
  in
  let public_series (entry : Engine.Db.Bracket.entry) =
    let matchup = entry.matchup in
    let in_series =
      List.filter (fun game -> game_series game = Json.int entry.id) games
    in
    match in_series with
    | [] -> None
    | _ ->
        let higher = abbr matchup.higher_id in
        let higher_wins, lower_wins =
          List.fold_left (played_for higher) (0, 0) in_series
        in
        Some
          Json.(
            obj
              [
                ("id", int entry.id);
                ("slot", string matchup.slot);
                ("round", string (Engine_backend.round matchup.round));
                ( "conference",
                  option
                    (fun conf -> string (Engine_backend.conference conf))
                    matchup.conference );
                ("higherSeedTeam", string higher);
                ("lowerSeedTeam", string (abbr matchup.lower_id));
                ("higherSeed", option int (playoff_seed matchup.higher_id));
                ("lowerSeed", option int (playoff_seed matchup.lower_id));
                ( "winnerTeam",
                  if entry.revealed then
                    option (fun id -> string (abbr id)) entry.winner_team_id
                  else null );
                ("revealed", bool entry.revealed);
                ("higherSeedWins", int higher_wins);
                ("lowerSeedWins", int lower_wins);
                ("games", list in_series);
              ])
  in
  Json.obj
    [
      ("seasonYear", Json.int season.year);
      ( "playIn",
        Json.list (List.filter (fun game -> game_series game = Json.null) games)
      );
      ("series", Json.list (List.filter_map public_series bracket.series));
    ]
