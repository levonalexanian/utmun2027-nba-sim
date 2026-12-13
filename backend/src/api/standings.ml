open Db

type team_record = {
  record : Engine.Standings.standing;
  seed : int;
  playoff_seed : int option;
  last_ten_wins : int;
  last_ten_losses : int;
  streak : string option;
}

let recent ?team db season =
  let filter column =
    if Option.is_some team then " WHERE " ^ column ^ "=?" else ""
  in
  rows db
    [ "teamId"; "lastTenWins"; "lastTenLosses"; "streak" ]
    ({sql|
      WITH finals AS (
        SELECT id,day,homeTeamId,awayTeamId,homeScore>awayScore AS homeWon
        FROM Game g WHERE seasonId=? AND |sql}
    ^ Engine.Game_sql.published_regular "g"
    ^ {sql| ), results AS (
        SELECT id,day,homeTeamId AS teamId,homeWon AS won FROM finals|sql}
    ^ filter "homeTeamId"
    ^ {sql|
        UNION ALL SELECT id,day,awayTeamId,1-homeWon FROM finals|sql}
    ^ filter "awayTeamId"
    ^ {sql|
      ), ranked AS (
        SELECT teamId,won,
          row_number() OVER (PARTITION BY teamId ORDER BY day DESC,id DESC) AS position,
          row_number() OVER (PARTITION BY teamId,won ORDER BY day DESC,id DESC) AS sameResult
        FROM results
      )
      SELECT teamId, SUM(position<=10 AND won=1) AS lastTenWins,
        SUM(position<=10 AND won=0) AS lastTenLosses,
        (CASE WHEN MAX(CASE WHEN position=1 THEN won END)=1 THEN 'W' ELSE 'L' END)
          || SUM(position=sameResult) AS streak
      FROM ranked GROUP BY teamId
    |sql}
    )
    (int season.League.id
    :: (match team with Some id -> [ int id; int id ] | None -> []))

let data ?team ?conference db season =
  let conferences =
    Option.fold
      ~none:[ Engine.East; Engine.West ]
      ~some:(fun conference -> [ conference ])
      conference
  in
  let* grouped =
    Engine_backend.conference_standings db ~season_id:season.League.id
      conferences
  in
  let* seeds =
    match season.phase with
    | League.Phase.Playoffs | Complete ->
        let* withheld =
          scalar_int db
            "SELECT EXISTS(SELECT 1 FROM Game WHERE seasonId=? AND \
             stage<>'PLAYOFFS' AND revealedAt IS NULL) AS value"
            [ int season.id ]
        in
        if withheld <> 0 then Lwt.return []
        else Engine_backend.seeds db ~season_id:season.id
    | _ -> Lwt.return []
  in
  let+ results = recent ?team db season in
  let results =
    List.map (fun row -> (League.integer "teamId" row, row)) results
  in
  let seeds =
    List.map (fun (seed : Engine.Db.Seed.t) -> (seed.team_id, seed)) seeds
  in
  let record (record : Engine.Standings.standing) =
    let recent = List.assoc_opt record.team.id results in
    let seed = List.assoc_opt record.team.id seeds in
    {
      record;
      seed = record.rank;
      playoff_seed = Option.bind seed (fun row -> row.playoff_seed);
      last_ten_wins =
        Option.fold ~none:0 ~some:(League.integer "lastTenWins") recent;
      last_ten_losses =
        Option.fold ~none:0 ~some:(League.integer "lastTenLosses") recent;
      streak = Option.map (League.string "streak") recent;
    }
  in
  List.map
    (fun (conference, teams) ->
      (Engine_backend.conference conference, List.map record teams))
    grouped

let group_rows = function
  | [] -> []
  | leader :: _ as teams ->
      List.map
        (fun team ->
          let record = team.record in
          let total = record.wins + record.losses in
          let games_back =
            float_of_int
              (leader.record.wins - record.wins + record.losses
             - leader.record.losses)
            /. 2.
          in
          Json.(
            obj
              [
                ("team", string record.team.abbr);
                ("seed", int team.seed);
                ("playoffSeed", option int team.playoff_seed);
                ("wins", int record.wins);
                ("losses", int record.losses);
                ( "winPct",
                  if total = 0 then null
                  else float (float_of_int record.wins /. float_of_int total) );
                ("gamesBack", float games_back);
                ("homeWins", int record.home_wins);
                ("homeLosses", int record.home_losses);
                ("awayWins", int record.away_wins);
                ("awayLosses", int record.away_losses);
                ("lastTenWins", int team.last_ten_wins);
                ("lastTenLosses", int team.last_ten_losses);
                ("streak", option string team.streak);
              ]))
        teams

let standings db req =
  let* season = League.find_season db (Input.year req) in
  let+ groups = data db season in
  let conferences =
    List.map
      (fun (conference, teams) ->
        Json.obj
          [
            ("conference", Json.string conference);
            ("teams", Json.list (group_rows teams));
          ])
      groups
  in
  let divisions =
    List.concat_map
      (fun (conference, teams) ->
        List.map
          (fun division ->
            let teams =
              List.filter
                (fun team -> team.record.team.division = division)
                teams
            in
            Json.obj
              [
                ("conference", Json.string conference);
                ("division", Json.string division);
                ("teams", Json.list (group_rows teams));
              ])
          (List.map (fun team -> team.record.team.division) teams
          |> List.sort_uniq String.compare))
      groups
  in
  Json.obj
    [
      ("seasonYear", Json.int season.year);
      ("conferences", Json.list conferences);
      ("divisions", Json.list divisions);
    ]

let teams db =
  rows ~booleans:[ "isExpansion" ] db
    ("wins" :: League.team_fields)
    ({sql|
      WITH revealed AS (
        SELECT CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END AS teamId
        FROM Game g JOIN LeagueSettings l ON l.currentSeasonId = g.seasonId
        WHERE |sql}
    ^ Engine.Game_sql.published_regular "g"
    ^ {sql| ), totals AS (SELECT teamId, COUNT(*) AS wins FROM revealed GROUP BY teamId)
      SELECT t.*, COALESCE(totals.wins, 0) AS wins FROM Team t
      LEFT JOIN totals ON t.id = totals.teamId ORDER BY t.name
    |sql}
    )
    []
