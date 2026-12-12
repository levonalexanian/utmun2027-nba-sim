open Db

let player_fields =
  [
    "id";
    "slug";
    "name";
    "position";
    "secondaryPosition";
    "team";
    "jerseyNumber";
    "salaryCost";
    "openingSalaryCost";
    "activeSalaryCost";
    "injured";
    "freeAgent";
    "prospect";
  ]

let player_bools = [ "injured"; "freeAgent"; "prospect" ]

let pool_columns =
  {sql|    (r.playerId IS NULL AND f.status = 'AVAILABLE') AS freeAgent,
    (dp.playerId IS NOT NULL AND r.playerId IS NULL
      AND (dp.draftYear > current.startYear OR (dp.draftYear=current.startYear
        AND current.phase IN ('EXPANSION_DRAFT','OFFSEASON','DRAFT_LOTTERY','DRAFT')))
      AND NOT EXISTS
       (SELECT 1 FROM DraftPick used WHERE used.selectedProspectId = dp.id)) AS prospect|sql}

let player_columns =
  {sql|
    p.id, p.slug, p.name, p.position, p.secondaryPosition, p.jerseyNumber,
    t.abbreviation AS team, p.openingSalaryCost, c.salaryCost AS activeSalaryCost,
    CASE WHEN r.playerId IS NULL THEN p.openingSalaryCost ELSE COALESCE(c.salaryCost, 0) END AS salaryCost,
    EXISTS (
      SELECT 1 FROM Injury i LEFT JOIN Game ig ON ig.id = i.gameId
      WHERE i.playerId = p.id AND i.seasonId = ls.currentSeasonId
        AND (CASE WHEN i.gameId IS NULL THEN i.gamesRemaining > 0 OR EXISTS (
               SELECT 1 FROM BoxScoreLine missed CROSS JOIN Game hidden ON hidden.id=missed.gameId
               WHERE missed.playerId=p.id AND hidden.seasonId=i.seasonId AND hidden.revealedAt IS NULL
                 AND hidden.status='FINAL' AND missed.dnpReason=i.description
                 AND hidden.playedAt >= CASE WHEN typeof(i.createdAt)='integer'
                   THEN i.createdAt ELSE |sql}
  ^ Engine.Game_sql.milliseconds "i.createdAt"
  ^ {sql| END
             )
             WHEN ig.revealedAt IS NULL THEN 0
             ELSE i.gamesOut > (
               SELECT COUNT(*) FROM BoxScoreLine played CROSS JOIN Game g ON g.id = played.gameId
               WHERE played.playerId = p.id AND g.seasonId = i.seasonId AND g.revealedAt IS NOT NULL
                 AND (CASE g.stage WHEN 'REGULAR_SEASON' THEN 0 WHEN 'PLAY_IN' THEN 1 ELSE 2 END, g.day)
                   > (CASE ig.stage WHEN 'REGULAR_SEASON' THEN 0 WHEN 'PLAY_IN' THEN 1 ELSE 2 END, ig.day)
             ) END)
    ) AS injured,
  |sql}
  ^ pool_columns

let player_joins =
  {sql|
    LEFT JOIN RosterSpot r ON r.playerId = p.id
    LEFT JOIN Team t ON r.teamId = t.id
    LEFT JOIN LeagueSettings ls ON ls.id = 1
    LEFT JOIN SimSeason current ON current.id = ls.currentSeasonId
    LEFT JOIN PlayerContract c ON c.playerId = p.id AND
  |sql}
  ^ Engine.Contract.effective ~contract:"c" ~year:"current.startYear"
  ^ {sql|
    LEFT JOIN FreeAgent f ON f.playerId = p.id AND f.seasonId = ls.currentSeasonId
    LEFT JOIN DraftProspect dp ON dp.playerId = p.id
  |sql}

let player_expr = object_expr ~booleans:player_bools player_fields

let player_rows ?(extra_bools = []) db extra suffix args =
  let additional =
    String.concat ""
      (List.map (fun (key, expr) -> ", " ^ expr ^ " AS " ^ key) extra)
  in
  rows
    ~booleans:(player_bools @ extra_bools)
    db
    (player_fields @ List.map fst extra)
    ("SELECT " ^ player_columns ^ additional ^ " FROM Player p " ^ player_joins
   ^ suffix)
    args

let roster db team_id =
  player_rows db
    [
      ("rotationOrder", "r.rotationOrder");
      ("isStarter", "r.isStarter");
      ("targetMinutes", "r.targetMinutes");
      ("overall", "rating.overall");
    ]
    ~extra_bools:[ "isStarter" ]
    " LEFT JOIN PlayerRating rating ON rating.playerId = p.id WHERE r.teamId = \
     ? ORDER BY r.rotationOrder IS NULL, r.rotationOrder, p.name, p.id"
    [ int team_id ]

let player db slug =
  let+ cards = player_rows db [] " WHERE p.slug = ?" [ text slug ] in
  resource "That player does not exist." cards

let fold_name name =
  let output = Buffer.create (String.length name) in
  let separator = ref false in
  let append part =
    if !separator && Buffer.length output > 0 then Buffer.add_char output '-';
    separator := false;
    Buffer.add_string output part
  in
  let lowercase u =
    match Uucp.Case.Map.to_lower u with
    | `Self -> [ u ]
    | `Uchars letters -> letters
  in
  let append_letter letter =
    match Uchar.to_int letter with
    | n when (n >= 97 && n <= 122) || (n >= 48 && n <= 57) ->
        append (String.make 1 (Char.chr n))
    | 0x0111 -> append "d"
    | 0x00f8 -> append "o"
    | 0x0142 -> append "l"
    | 0x00df -> append "ss"
    | 0x0131 -> append "i"
    | 0x00e6 -> append "ae"
    | 0x0153 -> append "oe"
    | 0x0027 | 0x002e | 0x2019 -> ()
    | _ -> (
        match Uucp.Gc.general_category letter with
        | `Mn | `Mc | `Me -> ()
        | _ -> separator := true)
  in
  let normalizer = Uunf.create `NFKD in
  let rec consume event =
    match Uunf.add normalizer event with
    | `Uchar letter ->
        List.iter append_letter (lowercase letter);
        consume `Await
    | `Await | `End -> ()
  in
  Uutf.String.fold_utf_8
    (fun () _ -> function
      | `Uchar letter -> consume (`Uchar letter)
      | `Malformed _ -> consume (`Uchar Uchar.rep))
    () name;
  consume `End;
  Buffer.contents output

let display_name_matches names db folded =
  if folded = "" then Lwt.return []
  else
    let+ players =
      match !names with
      | Some values -> Lwt.return values
      | None ->
          let+ players =
            rows db [ "id"; "name" ] "SELECT id,name FROM Player" []
          in
          let values =
            List.map
              (fun row ->
                (League.integer "id" row, fold_name (League.string "name" row)))
              players
          in
          names := Some values;
          values
    in
    let length = String.length folded in
    let contains name =
      let rec equal i j =
        j = length || (name.[i + j] = folded.[j] && equal i (j + 1))
      in
      let rec search i =
        i + length <= String.length name && (equal i 0 || search (i + 1))
      in
      search 0
    in
    List.filter_map
      (fun (id, name) -> if contains name then Some id else None)
      players

let players names db req =
  let team = Input.query_team req in
  let position =
    Input.query req "position"
      (Input.choice "position" [ "PG"; "SG"; "SF"; "PF"; "C" ])
  in
  let pool =
    Input.query req "pool"
      (Input.choice "pool" [ "ROSTER"; "FREE_AGENT"; "PROSPECT" ])
  in
  let name = Input.query req "q" (Input.text ~max:80 "q") in
  let folded = Option.map fold_name name |> Option.value ~default:"" in
  let limit, offset = Input.page req in
  let* () =
    match team with
    | None -> Lwt.return_unit
    | Some abbr -> Lwt.map ignore (League.team db abbr)
  in
  let* names = display_name_matches names db folded in
  let+ items =
    rows ~booleans:player_bools db
      (player_fields @ [ "draftYear"; "birthDate"; "heightInches"; "weightLbs" ])
      ("WITH page AS MATERIALIZED (SELECT p.id, " ^ pool_columns
     ^ " FROM Player p " ^ player_joins
     ^ {sql|
        WHERE (? IS NULL OR instr(lower(p.name), lower(?)) > 0 OR instr(p.slug, NULLIF(?, '')) > 0
               OR p.id IN (SELECT value FROM json_each(?)))
          AND (? IS NULL OR t.abbreviation = ?)
          AND (? IS NULL OR p.position = ? OR p.secondaryPosition = ?)
          AND CASE ? WHEN 'ROSTER' THEN r.playerId IS NOT NULL
                     WHEN 'FREE_AGENT' THEN freeAgent
                     WHEN 'PROSPECT' THEN prospect ELSE 1 END
        ORDER BY p.name COLLATE NOCASE, p.id LIMIT ? OFFSET ?
      ) SELECT |sql}
     ^ player_columns
     ^ ", COALESCE(dp.draftYear, p.draftYear) AS draftYear, p.birthDate, \
        p.heightInches, p.weightLbs FROM page JOIN Player p ON p.id=page.id "
     ^ player_joins ^ " ORDER BY p.name COLLATE NOCASE,p.id")
      [
        option text name;
        option text name;
        text folded;
        text (Json.to_string (Json.ints names));
        option text team;
        option text team;
        option text position;
        option text position;
        option text position;
        option text pool;
        int (limit + 1);
        int offset;
      ]
  in
  League.page [] "players" limit offset items

let contract_fields =
  [ "status"; "salaryCost"; "startSeasonYear"; "endSeasonYear" ]

let contract db player_id =
  maybe db contract_fields "SELECT * FROM PlayerContract WHERE playerId = ?"
    [ int player_id ]

let bio_fields =
  [
    "birthDate";
    "heightInches";
    "weightLbs";
    "country";
    "college";
    "previousTeam";
    "draftYear";
    "draftPickNumber";
    "draftClassYear";
    "yearsPro";
    "salary2025Usd";
    "noHistoryReason";
  ]

let rating_fields =
  [
    "basis";
    "offense";
    "defense";
    "shooting";
    "playmaking";
    "rebounding";
    "durability";
    "overall";
  ]

let season_stat_fields = [ "seasonYear"; "games"; "starts" ] @ Games.numeric

let stats db player_id =
  rows db season_stat_fields
    ({sql|
      SELECT s.startYear AS seasonYear, COUNT(*) AS games, SUM(b.isStarter) AS starts,
    |sql}
    ^ Games.stat_sums Games.numeric
    ^ {sql|
      FROM BoxScoreLine b JOIN Game g ON b.gameId = g.id JOIN SimSeason s ON s.id = g.seasonId
      WHERE b.playerId = ? AND |sql}
    ^ Engine.Game_sql.published_regular "g"
    ^ {sql| AND b.minutes > 0
      GROUP BY s.id ORDER BY s.startYear DESC
    |sql}
    )
    [ int player_id ]

let historical_stats db player_id =
  rows db
    (season_stat_fields
    @ [
        "teamCode";
        "trueShootingPct";
        "effectiveFieldGoalPct";
        "usagePct";
        "per";
        "winShares";
        "boxPlusMinus";
        "vorp";
      ])
    "SELECT * FROM HistoricalSeasonStat WHERE playerId = ? ORDER BY seasonYear \
     DESC, teamCode <> 'TOT', teamCode"
    [ int player_id ]

let profile db req =
  let* season = League.find_season db (Input.year req) in
  let* card = player db (Input.param_slug req) in
  let pid = League.integer "id" card in
  let* bio =
    one db bio_fields
      {sql|
      SELECT p.birthDate, p.heightInches, p.weightLbs, p.country, p.college, p.previousTeam,
        COALESCE(pick.draftYear,p.draftYear) AS draftYear,
        COALESCE(pick.pickNumber,p.draftPickNumber) AS draftPickNumber,
        dp.draftYear AS draftClassYear,
        p.yearsPro, p.salary2025Usd, p.noHistoryReason
      FROM Player p LEFT JOIN DraftProspect dp ON dp.playerId=p.id
      LEFT JOIN DraftPick pick ON pick.selectedProspectId=dp.id AND pick.status='USED'
      WHERE p.id=?|sql}
      [ int pid ]
  in
  let* ratings =
    maybe db rating_fields "SELECT * FROM PlayerRating WHERE playerId = ?"
      [ int pid ]
  in
  let* contract = contract db pid in
  let* historical = historical_stats db pid in
  let* stats = stats db pid in
  let+ log = Games.player_game_log db season pid in
  let current =
    List.find_opt
      (fun row -> League.integer "seasonYear" row = season.year)
      stats
  in
  Json.(
    obj
      [
        ("player", card);
        ("bio", bio);
        ("ratings", option Fun.id ratings);
        ("contract", option Fun.id contract);
        ("historicalStats", list historical);
        ("currentSeasonStats", option Fun.id current);
        ("seasonStats", list stats);
        ("gameLog", list log);
      ])

let tactics_fields =
  [
    "pace";
    "threePointEmphasis";
    "defensiveFocus";
    "loadManagement";
    "developmentPlan";
    "notes";
  ]

let staff_fields = [ "role"; "name"; "quality"; "plan" ]

let tactics db team_id =
  maybe db tactics_fields "SELECT * FROM TeamTactics WHERE teamId = ?"
    [ int team_id ]

let staff db team_id =
  rows db staff_fields "SELECT * FROM TeamStaff WHERE teamId = ? ORDER BY role"
    [ int team_id ]

let leader_columns =
  [
    ("PTS", "AVG(b.points)");
    ("REB", "AVG(b.rebounds)");
    ("AST", "AVG(b.assists)");
    ("STL", "AVG(b.steals)");
    ("BLK", "AVG(b.blocks)");
    ("TOV", "AVG(b.turnovers)");
    ("MIN", "AVG(b.minutes)");
    ( "FG_PCT",
      "SUM(b.fieldGoalsMade) * 1.0 / NULLIF(SUM(b.fieldGoalsAttempted), 0)" );
    ("THREE_PCT", "SUM(b.threesMade) * 1.0 / NULLIF(SUM(b.threesAttempted), 0)");
    ( "FT_PCT",
      "SUM(b.freeThrowsMade) * 1.0 / NULLIF(SUM(b.freeThrowsAttempted), 0)" );
  ]

let season_totals db season =
  let columns =
    List.map
      (fun (stat, expression) -> expression ^ " AS " ^ stat)
      leader_columns
    |> String.concat ","
  in
  let+ totals =
    rows db
      ("playerId" :: "games" :: List.map fst leader_columns)
      ("SELECT b.playerId, COUNT(*) AS games, " ^ columns
     ^ " FROM Game g JOIN BoxScoreLine b ON g.id=b.gameId WHERE g.seasonId=? \
        AND "
      ^ Engine.Game_sql.published_regular "g"
      ^ " AND b.minutes>0 GROUP BY b.playerId")
      [ int season.League.id ]
  in
  Json.to_string (Json.list totals)

let leaders totals db req =
  let stat =
    Input.query req "stat" (Input.choice "stat" (List.map fst leader_columns))
    |> Option.value ~default:"PTS"
  in
  let limit =
    Input.query req "limit" (Input.parse_int ~max:100 "limit")
    |> Option.value ~default:20
  in
  let* season = League.find_season db (Input.year req) in
  let* min_games =
    scalar_int db
      ({sql|
        WITH teams AS (
          SELECT MAX(1, COUNT(*)) AS teamCount FROM SeasonTeam WHERE seasonId = ?
        ), games AS (
          SELECT COUNT(*) AS gameCount FROM Game g
          WHERE g.seasonId = ? AND |sql}
      ^ Engine.Game_sql.published_regular "g"
      ^ {sql| )
        SELECT MAX(1, (gameCount + teamCount - 1) / teamCount) AS value FROM games, teams
      |sql}
      )
      [ int season.id; int season.id ]
  in
  let* stats = totals req season.id (fun () -> season_totals db season) in
  let+ ranked =
    query db
      ("WITH stats AS MATERIALIZED (SELECT value->>'playerId' AS \
        playerId,value->>'games' AS games, value->>'" ^ stat
     ^ "' AS score FROM json_each(?) WHERE games>=? AND score IS NOT NULL \
        ORDER BY score DESC,games DESC,playerId LIMIT ?), cards AS (SELECT \
        stats.games, stats.score AS value, " ^ player_columns
     ^ " FROM stats JOIN Player p ON p.id = stats.playerId " ^ player_joins
     ^ " ORDER BY stats.score DESC, stats.games DESC, p.id) SELECT \
        json_object('player', " ^ player_expr
     ^ ", 'games', v.games, 'value', v.value) FROM cards v")
      [ text stats; int min_games; int limit ]
  in
  let ranked =
    List.mapi
      (fun i row -> Json.extend row [ ("rank", Json.int (i + 1)) ])
      ranked
  in
  Json.obj
    [
      ("seasonYear", Json.int season.year);
      ("stat", Json.string stat);
      ("minGames", Json.int min_games);
      ("leaders", Json.list ranked);
    ]

let pick_fields =
  [
    "id";
    "year";
    "round";
    "originalTeam";
    "ownerTeam";
    "originalPickNumber";
    "pickNumber";
    "status";
    "protectionNotes";
    "resolutionNotes";
    "playerSlug";
    "playerName";
    "moraleBoost";
  ]

let picks ?(admin = false) db where params =
  let pick_num =
    if admin then "d.pickNumber"
    else
      Printf.sprintf
        {sql|CASE WHEN s.lotterySeed IS NOT NULL AND s.lotteryRevealedCount < %d
             AND d.pickNumber BETWEEN 1 AND %d - s.lotteryRevealedCount THEN NULL ELSE d.pickNumber END|sql}
        Engine.Draft_rules.lottery_slots Engine.Draft_rules.lottery_slots
  in
  rows ~booleans:[ "moraleBoost" ] db pick_fields
    ("SELECT d.id, d.draftYear AS year, d.round, o.abbreviation AS \
      originalTeam, " ^ "t.abbreviation AS ownerTeam, d.originalPickNumber, "
   ^ pick_num ^ " AS pickNumber,"
   ^ {sql|
       d.status, d.protectionNotes, d.resolutionNotes, p.slug AS playerSlug, p.name AS playerName, d.moraleBoost
       FROM DraftPick d JOIN Team o ON d.originalTeamId = o.id
       LEFT JOIN Team t ON t.id = d.ownerTeamId LEFT JOIN DraftProspect dp ON dp.id = d.selectedProspectId
       LEFT JOIN Player p ON p.id = dp.playerId LEFT JOIN SimSeason s ON s.startYear = d.draftYear WHERE
     |sql}
   ^ where ^ " ORDER BY d.draftYear, " ^ pick_num ^ " IS NULL, " ^ pick_num
   ^ ", d.round, o.abbreviation")
    params

let on_the_clock db year =
  scalar db
    {sql|SELECT (SELECT id FROM DraftPick WHERE draftYear=? AND pickNumber IS NOT NULL
           AND status IN ('AVAILABLE','UNRESOLVED') ORDER BY pickNumber LIMIT 1) AS value|sql}
    [ int year ]

let draft ?(admin = false) db year =
  let* year =
    match year with
    | Some y -> Lwt.return y
    | None ->
        let+ season = League.current db in
        season.year
  in
  let* exists =
    scalar_int db
      "SELECT EXISTS(SELECT 1 FROM DraftClass WHERE draftYear=?) AS value"
      [ int year ]
  in
  if exists = 0 then Error.not_found "That draft class does not exist.";
  let* lottery =
    maybe ~booleans:[ "ran" ] db
      [ "ran"; "revealedCount"; "phase" ]
      "SELECT lotterySeed IS NOT NULL AS ran, lotteryRevealedCount AS \
       revealedCount, phase FROM SimSeason WHERE startYear = ?"
      [ int year ]
  in
  let phase = Option.fold ~none:Json.null ~some:(Json.get "phase") lottery in
  let lottery =
    Option.value lottery
      ~default:
        (Json.obj [ ("ran", Json.bool false); ("revealedCount", Json.int 0) ])
  in
  let lottery = Json.obj (List.remove_assoc "phase" (Json.fields lottery)) in
  let revealed = League.integer "revealedCount" lottery in
  let* teams =
    if phase = Json.string "DRAFT_LOTTERY" && not (League.boolean "ran" lottery)
    then
      let+ odds = Engine_backend.lottery_odds db ~year in
      odds
      |> List.sort (fun (a, wa) (b, wb) ->
          match Int.compare wb wa with
          | 0 -> String.compare a b
          | comparison -> comparison)
      |> List.map (fun (team, weight) ->
          Json.obj [ ("team", Json.string team); ("weight", Json.int weight) ])
    else
      rows db [ "team"; "weight" ]
        {sql|
        SELECT t.abbreviation AS team, st.lotteryWeight AS weight
        FROM SeasonTeam st JOIN SimSeason s ON s.id = st.seasonId JOIN Team t ON t.id = st.teamId
        WHERE s.startYear = ? AND st.lotteryWeight IS NOT NULL ORDER BY st.lotteryWeight DESC, t.abbreviation
      |sql}
        [ int year ]
  in
  let* slots =
    rows db [ "pickNumber"; "team" ]
      {sql|
        SELECT st.lotteryOrder AS pickNumber, t.abbreviation AS team
        FROM SeasonTeam st JOIN SimSeason s ON s.id = st.seasonId JOIN Team t ON t.id = st.teamId
        WHERE s.startYear = ? AND st.lotteryOrder > ? ORDER BY st.lotteryOrder DESC
      |sql}
      [
        int year;
        int (if admin then 0 else Engine.Draft_rules.lottery_slots - revealed);
      ]
  in
  let* picks = picks ~admin db "d.draftYear = ?" [ int year ] in
  let* on_the_clock =
    if phase = Json.string "DRAFT" then on_the_clock db year
    else Lwt.return Json.null
  in
  let+ prospects =
    query db
      ("SELECT json_object('id', v.prospectId, 'scoutingRank', v.scoutingRank, \
        'scoutingNotes', v.scoutingNotes, 'player', " ^ player_expr
     ^ ") FROM (SELECT " ^ player_columns
     ^ ", dp.id AS prospectId, dp.scoutingRank, dp.scoutingNotes FROM Player p "
     ^ player_joins
     ^ " WHERE dp.draftYear = ? AND NOT EXISTS (SELECT 1 FROM DraftPick used \
        WHERE used.selectedProspectId=dp.id) ORDER BY dp.scoutingRank) v")
      [ int year ]
  in
  Json.(
    obj
      [
        ("year", int year);
        ( "lottery",
          extend lottery
            [
              ( "total",
                int
                  (if year = Engine.Draft_rules.opening_year then 0
                   else Engine.Draft_rules.lottery_slots) );
              ("teams", list teams);
              ("slots", list slots);
            ] );
        ("picks", list picks);
        ("onTheClock", on_the_clock);
        ("prospects", list prospects);
      ])

let free_agents ?id db season =
  query db
    ("SELECT json_object('id', v.listingId, 'status', v.status, 'player', "
   ^ player_expr
   ^ {sql|, 'allowedTeams', json(v.allowedTeams), 'signedTeam', v.signedTeam,
       'salaryCost', v.signedSalary, 'notes', v.notes) FROM (SELECT |sql}
   ^ player_columns
   ^ {sql|,
       fa.id AS listingId, fa.status, winner.abbreviation AS signedTeam, b.salaryCost AS signedSalary, fa.notes,
       (SELECT json_group_array(abbreviation) FROM (
         SELECT at.abbreviation FROM FreeAgentAllowedTeam ft JOIN Team at ON at.id = ft.teamId
         WHERE ft.freeAgentId = fa.id ORDER BY at.abbreviation)) AS allowedTeams
       FROM FreeAgent fa JOIN Player p ON p.id = fa.playerId
     |sql}
   ^ player_joins
   ^ {sql|
       LEFT JOIN FreeAgentBid b ON b.freeAgentId = fa.id AND b.bidRound = fa.bidRound AND b.status = 'APPROVED'
       LEFT JOIN Team winner ON winner.id = b.teamId
       WHERE fa.seasonId = ? AND (? IS NULL OR fa.id = ?) ORDER BY p.name, fa.id) v
     |sql}
    )
    [ int season.League.id; option int id; option int id ]
