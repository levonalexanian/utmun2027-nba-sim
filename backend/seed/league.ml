open Value

exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt

type opening = { teams : row list; settings : row; seasons : row list }

let league_sql seed_dir =
  Text.read_utf8 (Filename.concat seed_dir "00_league.sql")

let opening seed_dir =
  let sql = league_sql seed_dir in
  let start =
    let marker = "INSERT INTO " in
    let rec find index =
      if index + String.length marker > String.length sql then
        fail "Expected opening inserts in 00_league.sql"
      else if
        (index = 0 || sql.[index - 1] = '\n')
        && String.sub sql index (String.length marker) = marker
      then index
      else find (index + 1)
    in
    find 0
  in
  Sql.with_db ":memory:" (fun db ->
      Sql.exec db (String.sub sql 0 start);
      {
        teams =
          Sql.query db {|SELECT * FROM "opening_teams" ORDER BY abbreviation|};
        settings =
          Option.get (Sql.query_one db {|SELECT * FROM "opening_settings"|});
        seasons =
          Sql.query db {|SELECT * FROM "opening_seasons" ORDER BY "startYear"|};
      })

let add_players db (people : Inputs.person list) teams opening_season_id rosters
    current_year =
  List.iter
    (fun (person : Inputs.person) ->
      try
        let opening_salary_cost =
          Ratings.salary_tier (field person.player "salary2025Usd")
        in
        let bio =
          person.player @ [ ("openingSalaryCost", Int opening_salary_cost) ]
        in
        let team_id code =
          match List.assoc_opt code teams with
          | Some id -> Int id
          | None -> Null
        in
        let history =
          List.map
            (fun row ->
              let code = text row "teamCode" in
              row @ [ ("teamId", if code = "TOT" then Null else team_id code) ])
            person.stats
        in
        let rating =
          Ratings.player_ratings person.player person.totals
            (Option.bind person.prospect (fun prospect ->
                 int_opt prospect "scoutingRank"))
        in
        match
          Sql.query_one db ~params:[ Text person.slug ]
            {|SELECT * FROM "Player" WHERE "slug" = ?|}
        with
        | Some saved ->
            let id = field saved "id" in
            let saved_prospect =
              Sql.query_one db ~params:[ id ]
                {|SELECT * FROM "DraftProspect" WHERE "playerId" = ?|}
            in
            let saved_rating =
              Sql.query_one db ~params:[ id ]
                {|SELECT * FROM "PlayerRating" WHERE "playerId" = ?|}
            in
            let saved_history =
              Sql.query db ~params:[ id ]
                {|SELECT * FROM "HistoricalSeasonStat" WHERE "playerId" = ?|}
            in
            let prospect_matches =
              match (person.prospect, saved_prospect) with
              | Some prospect, Some saved -> same_facts saved prospect
              | None, None -> true
              | _ -> false
            in
            let rating_matches =
              match saved_rating with
              | Some saved -> same_facts saved rating
              | None -> false
            in
            if
              not
                (same_facts saved bio
                && Inputs.same_history saved_history history
                && prospect_matches && rating_matches)
            then
              fail
                "Loaded bio, history, prospect or ratings differ from seed; \
                 rebuild the scratch DB"
        | None ->
            let player_id = Int (Sql.insert db "Player" bio) in
            List.iter
              (fun row ->
                ignore
                  (Sql.insert db "HistoricalSeasonStat"
                     (row @ [ ("playerId", player_id) ])))
              history;
            Option.iter
              (fun prospect ->
                ignore
                  (Sql.insert db "DraftProspect"
                     (prospect @ [ ("playerId", player_id) ])))
              person.prospect;
            ignore
              (Sql.insert db "PlayerRating"
                 (rating @ [ ("playerId", player_id) ]));
            if person.group = "players" then begin
              let ({ team; rotation_order; is_starter } : Inputs.assignment) =
                List.assoc person.slug rosters
              in
              let spot =
                [
                  ("playerId", player_id);
                  ("teamId", team_id team);
                  ("rotationOrder", Int rotation_order);
                  ("isStarter", Int is_starter);
                ]
              in
              ignore (Sql.insert db "OpeningRosterSpot" spot);
              ignore (Sql.insert db "RosterSpot" spot);
              ignore
                (Sql.insert db "PlayerContract"
                   [
                     ("playerId", player_id);
                     ("status", Text "ACTIVE");
                     ("salaryCost", Int opening_salary_cost);
                     ("startSeasonYear", Int current_year);
                   ])
            end
            else if person.group = "free-agents" then
              ignore
                (Sql.insert db "FreeAgent"
                   [ ("playerId", player_id); ("seasonId", opening_season_id) ])
      with
      | Error message | Sql.Error message -> fail "%s: %s" person.file message
      | Sqlite3.Error message | Sqlite3.SqliteError message ->
          fail "%s: %s" person.file message)
    people

let insert_seed db ~seed_dir (inputs : Inputs.inputs) rosters =
  let opening = opening seed_dir in
  let current_year = int opening.settings "currentYear" in
  Sql.exec db (league_sql seed_dir);
  let opening_season_id =
    match
      Sql.query_one db ~params:[ Int current_year ]
        {|SELECT "id" FROM "SimSeason" WHERE "startYear" = ?|}
    with
    | Some row -> field row "id"
    | None -> fail "Missing the opening season"
  in
  let teams =
    Sql.query db {|SELECT "abbreviation", "id" FROM "Team"|}
    |> List.map (fun row -> (text row "abbreviation", int row "id"))
  in
  add_players db inputs.people teams opening_season_id rosters current_year;
  List.iter
    (fun ({ pick_file; assets; _ } : Inputs.pick_file) ->
      List.iter
        (fun asset ->
          let draft_year = int asset "draftYear" in
          let round = int asset "round" in
          try
            let original = List.assoc (text asset "originalTeam") teams in
            if
              not
                (Sql.exists db
                   ~params:[ Int draft_year; Int round; Int original ]
                   {|SELECT 1 FROM "DraftPick" WHERE "draftYear" = ? AND "round" = ? AND "originalTeamId" = ?|})
            then
              let row =
                List.filter
                  (fun (key, _) -> key <> "originalTeam" && key <> "ownerTeam")
                  asset
                @ [
                    ("originalTeamId", Int original);
                    ( "ownerTeamId",
                      match text_opt asset "ownerTeam" with
                      | Some owner -> Int (List.assoc owner teams)
                      | None -> Null );
                  ]
              in
              ignore (Sql.insert db "DraftPick" row)
          with Sql.Error message | Sqlite3.Error message ->
            fail "%s: %d round %d: %s" pick_file draft_year round message)
        assets)
    inputs.picks;
  match Sql.query_one db "PRAGMA foreign_key_check" with
  | Some violation ->
      fail "Foreign key failure: %s"
        (String.concat ", "
           (List.map (fun (k, v) -> k ^ "=" ^ Value.to_string v) violation))
  | None -> ()

let apply db ~seed_dir inputs rosters =
  Sql.exec db "BEGIN IMMEDIATE";
  match insert_seed db ~seed_dir inputs rosters with
  | () -> Sql.exec db "COMMIT"
  | exception error ->
      ignore (Sqlite3.exec db "ROLLBACK");
      raise error
