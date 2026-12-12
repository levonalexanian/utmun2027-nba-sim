open Db

let stages = List.map Engine.stage_name Engine.stages

let revealed_feeders ~slot ~prior_column ~prior_games graph =
  let feeders choose =
    "CASE " ^ slot
    ^ String.concat ""
        (List.map
           (fun (target, pair) ->
             Printf.sprintf " WHEN '%s' THEN '%s'" target (choose pair))
           graph)
    ^ " END"
  in
  Printf.sprintf
    "(%s NOT IN (%s) OR 2=(SELECT COUNT(*) FROM %s AND %s IN (%s,%s)))" slot
    (String.concat "," (List.map (fun (target, _) -> "'" ^ target ^ "'") graph))
    prior_games prior_column (feeders fst) (feeders snd)

let visible_series =
  revealed_feeders ~slot:"p.slot" ~prior_column:"prior.slot"
    ~prior_games:
      "PlayoffSeries prior WHERE prior.seasonId=p.seasonId AND \
       prior.revealedAt IS NOT NULL"
    Engine.Postseason.playoff_feeders
  ^ " AND "
  ^ {sql|(p.round='FIRST_ROUND' OR NOT EXISTS (
     SELECT 1 FROM PlayoffSeries prior WHERE prior.seasonId=p.seasonId AND prior.revealedAt IS NULL AND
       prior.round=CASE p.round WHEN 'CONFERENCE_SEMIFINALS' THEN 'FIRST_ROUND'
         WHEN 'CONFERENCE_FINALS' THEN 'CONFERENCE_SEMIFINALS' WHEN 'FINALS' THEN 'CONFERENCE_FINALS' END
  ))|sql}

let visible =
  "(g.stage='REGULAR_SEASON' OR (g.stage='PLAY_IN' AND "
  ^ revealed_feeders ~slot:"g.playInSlot" ~prior_column:"prior.playInSlot"
      ~prior_games:
        "Game prior WHERE prior.seasonId=g.seasonId AND prior.revealedAt IS \
         NOT NULL"
      Engine.Postseason.play_in_feeders
  ^ ") OR (g.stage='PLAYOFFS' AND EXISTS (SELECT 1 FROM PlayoffSeries p WHERE \
     p.id=g.seriesId AND " ^ visible_series
  ^ {sql|
    ) AND (g.revealedAt IS NOT NULL OR g.seriesGameNumber =
      (SELECT COUNT(*) + 1 FROM Game prior WHERE prior.seriesId = g.seriesId AND prior.revealedAt IS NOT NULL)))
    ) |sql}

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

let stage_length season stage =
  "(SELECT COALESCE(MAX(day),0) FROM Game WHERE seasonId=" ^ season
  ^ " AND stage='" ^ stage ^ "')"

let calendar_offset ~stage ~season =
  Engine.Game_sql.stage_offset ~stage
    ~regular_length:(stage_length season "REGULAR_SEASON")
    ~play_in_length:(stage_length season "PLAY_IN")

let game_day =
  "g.day + " ^ calendar_offset ~stage:"g.stage" ~season:"g.seasonId"

type visibility = Public | Private

let select ?(extra = "") ?(source = "Game g") ?(join = "") visibility =
  let projection =
    match visibility with
    | Public ->
        {sql|
          CASE WHEN g.revealedAt IS NULL THEN 'SCHEDULED' ELSE g.status END AS status,
          CASE WHEN g.revealedAt IS NOT NULL THEN g.homeScore END AS homeScore,
          CASE WHEN g.revealedAt IS NOT NULL THEN g.awayScore END AS awayScore,
          CASE WHEN g.revealedAt IS NULL THEN 0 ELSE g.overtimePeriods END AS overtimePeriods,
        |sql}
    | Private -> "g.status,g.homeScore,g.awayScore,g.overtimePeriods,"
  in
  "SELECT g.id,s.startYear AS seasonYear,g.stage," ^ game_day ^ " AS day,"
  ^ "h.abbreviation AS homeTeam,a.abbreviation AS awayTeam," ^ projection
  ^ {sql|
      g.revealedAt IS NOT NULL AS revealed,g.playInSlot,g.seriesId,g.seriesGameNumber |sql}
  ^ extra ^ " FROM " ^ source
  ^ {sql| JOIN SimSeason s ON g.seasonId=s.id
      JOIN Team h ON g.homeTeamId=h.id JOIN Team a ON g.awayTeamId=a.id
  |sql}
  ^ join

let list ?(visibility = Public) db where args =
  let condition =
    match visibility with Public -> visible ^ " AND " | Private -> ""
  in
  rows ~booleans:[ "revealed" ] db fields
    (select visibility ^ " WHERE " ^ condition ^ where)
    args

let latest_day db season stage =
  let+ day =
    scalar db
      ({sql|
      SELECT COALESCE(MAX(CASE WHEN g.revealedAt IS NOT NULL THEN |sql}
     ^ game_day ^ " END), MIN(" ^ game_day
     ^ {sql|)) AS value
      FROM Game g WHERE g.seasonId = ? AND (? IS NULL OR g.stage = ?) AND
    |sql}
     ^ visible)
      [ int season.League.id; option text stage; option text stage ]
  in
  match day with `Int day -> Some day | _ -> None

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
    | _ -> Lwt.return day
  in
  let* day_filter =
    match day with
    | None -> Lwt.return []
    | Some day ->
        let+ lengths =
          one db [ "regular"; "playIn" ]
            ("SELECT "
            ^ stage_length "?" "REGULAR_SEASON"
            ^ " AS regular," ^ stage_length "?" "PLAY_IN" ^ " AS playIn")
            [ int season.id; int season.id ]
        in
        let regular = League.integer "regular" lengths
        and play_in = League.integer "playIn" lengths in
        let stage, local =
          if day <= regular then ("REGULAR_SEASON", day)
          else if day <= regular + play_in then ("PLAY_IN", day - regular)
          else ("PLAYOFFS", day - regular - play_in)
        in
        [ ("g.stage=? AND g.day=?", [ text stage; int local ]) ]
  in
  let filters =
    [ ("g.seasonId=?", [ int season.id ]) ]
    @ day_filter
    @ (match team_id with
      | None -> []
      | Some team ->
          [ ("(g.homeTeamId=? OR g.awayTeamId=?)", [ int team; int team ]) ])
    @
    match stage with
    | None -> []
    | Some stage -> [ ("g.stage=?", [ text stage ]) ]
  in
  let+ games =
    list db
      (String.concat " AND " (List.map fst filters)
      ^ " ORDER BY day,g.id LIMIT ? OFFSET ?")
      (List.concat_map snd filters @ [ int (limit + 1); int offset ])
  in
  League.page
    [ ("seasonYear", Json.int season.year); ("day", Json.option Json.int day) ]
    "games" limit offset games

let counting = Engine.box_counting_fields
let numeric = "minutes" :: counting

let line_fields =
  [ "playerSlug"; "playerName"; "isStarter"; "plusMinus"; "dnpReason" ]
  @ numeric

let line_projection =
  "p.slug AS playerSlug,p.name AS playerName,"
  ^ String.concat ","
      (List.map
         (fun field -> "b." ^ field)
         ([ "isStarter"; "plusMinus"; "dnpReason" ] @ numeric))

let stat_sums fields =
  String.concat ", "
    (List.map (fun field -> "SUM(b." ^ field ^ ") AS " ^ field) fields)

let player_game_log db season player =
  query db
    ("SELECT json_object('game',"
    ^ object_expr ~booleans:[ "revealed" ] fields
    ^ ",'team',v.team,'line',"
    ^ object_expr ~booleans:[ "isStarter" ] line_fields
    ^ ") FROM ("
    ^ select Public
        ~extra:(",t.abbreviation AS team," ^ line_projection)
        ~source:"BoxScoreLine b CROSS JOIN Game g ON g.id=b.gameId"
        ~join:"JOIN Player p ON p.id=b.playerId JOIN Team t ON t.id=b.teamId"
    ^ " WHERE b.playerId=? AND g.seasonId=? AND "
    ^ Engine.Game_sql.published_final "g"
    ^ " AND " ^ visible ^ " ORDER BY day DESC,g.id DESC LIMIT 25) v")
    [ int player; int season.League.id ]

let box db game_id =
  let* games = list db "g.id = ?" [ int game_id ] in
  let game = resource "That game is unavailable." games in
  let revealed = League.boolean "revealed" game in
  let* lines =
    if revealed then
      rows ~booleans:[ "isStarter" ] db ("team" :: line_fields)
        ("SELECT t.abbreviation AS team," ^ line_projection
       ^ {sql| FROM BoxScoreLine b JOIN Player p ON b.playerId = p.id JOIN Team t ON b.teamId = t.id
          WHERE b.gameId = ? ORDER BY b.isStarter DESC, b.minutes DESC, p.name, p.id |sql}
        )
        [ int game_id ]
    else Lwt.return []
  in
  let* injuries =
    if revealed then
      rows db
        [ "playerSlug"; "playerName"; "description"; "gamesOut" ]
        "SELECT p.slug AS playerSlug, p.name AS playerName, i.description, \
         i.gamesOut FROM Injury i JOIN Player p ON p.id = i.playerId WHERE \
         i.gameId = ? ORDER BY i.id"
        [ int game_id ]
    else Lwt.return []
  in
  let+ totals =
    if not revealed then Lwt.return []
    else
      rows db
        ("team" :: "plusMinus" :: numeric)
        ("SELECT t.abbreviation AS team,CASE WHEN b.teamId=g.homeTeamId THEN \
          g.homeScore-g.awayScore ELSE g.awayScore-g.homeScore END AS \
          plusMinus," ^ stat_sums numeric
       ^ " FROM BoxScoreLine b JOIN Team t ON t.id=b.teamId JOIN Game g ON \
          g.id=b.gameId WHERE b.gameId=? GROUP BY b.teamId")
        [ int game_id ]
  in
  let omit_team line = Json.obj (List.remove_assoc "team" (Json.fields line)) in
  let home = League.string "homeTeam" game
  and away = League.string "awayTeam" game in
  if
    List.exists
      (fun line -> not (List.mem (League.string "team" line) [ home; away ]))
      totals
  then failwith "A box score includes a team outside the game";
  let box_score team =
    let for_team row = League.string "team" row = team in
    Json.obj
      [
        ("team", Json.string team);
        ("lines", Json.list (List.filter for_team lines |> List.map omit_team));
        ("totals", Json.option omit_team (List.find_opt for_team totals));
      ]
  in
  Json.obj
    [
      ("game", game);
      ("home", box_score home);
      ("away", box_score away);
      ("injuries", Json.list injuries);
    ]

let playoffs db req =
  let* season = League.find_season db (Input.year req) in
  let* games =
    list db "g.seasonId = ? AND g.stage <> 'REGULAR_SEASON' ORDER BY day, g.id"
      [ int season.id ]
  in
  let* series = Engine_backend.bracket_series db ~season_id:season.id in
  let* seeds = Engine_backend.seeds db ~season_id:season.id in
  let+ teams = League.team_directory db in
  let teams = List.map (fun (abbr, id) -> (id, abbr)) teams in
  let abbr id = List.assoc id teams in
  let playoff_seed id =
    List.find_map
      (fun (seed : Engine.Db.Seed.t) ->
        if seed.team_id = id then seed.playoff_seed else None)
      seeds
  in
  let series_games = Hashtbl.create 15 in
  List.iter
    (fun game ->
      match Json.get "seriesId" game with
      | `Int id ->
          let existing =
            Hashtbl.find_opt series_games id |> Option.value ~default:[]
          in
          Hashtbl.replace series_games id (game :: existing)
      | _ -> ())
    games;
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
      Hashtbl.find_opt series_games entry.id
      |> Option.fold ~none:[] ~some:List.rev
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
        Json.list
          (List.filter (fun game -> Json.get "seriesId" game = Json.null) games)
      );
      ("series", Json.list (List.filter_map public_series series));
    ]
