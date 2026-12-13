open Lwt.Syntax
open Harness
open Api_json
module Value = Seed.Value

let published_games api =
  let get = Api_http.get api in
  let slug_of n = "api-fixture-bos-" ^ string_of_int n in
  Api_http.database api (fun db ->
      Database.exec db
        {|UPDATE SimSeason SET phase='PLAYOFFS' WHERE id=1;
          UPDATE SeasonTeam SET conferenceSeed=1, playoffSeed=1 WHERE seasonId=1 AND teamId=1;|};
      let game ?(revealed = Value.Int 1) ?slot day home away margin =
        let stage =
          if Option.is_some slot then "PLAY_IN" else "REGULAR_SEASON"
        in
        Value.int
          (Database.one db
             ~params:
               [
                 Value.Text stage;
                 Value.Int day;
                 Value.Int home;
                 Value.Int away;
                 Value.Int (100 + margin);
                 Value.Int 100;
                 (match slot with
                 | Some slot -> Value.Text slot
                 | None -> Value.Null);
                 revealed;
               ]
             {|INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,seed,status,homeScore,awayScore,playInSlot,revealedAt)
               VALUES(1,?,?,?,?,1,'FINAL',?,?,?,?) RETURNING id|})
          "id"
      in
      let first = game 1 1 2 10 in
      let second = game 2 2 1 (-10) in
      for day = 3 to 11 do
        ignore (game day 1 2 10)
      done;
      for day = 1 to 12 do
        ignore (game day 6 7 20)
      done;
      for day = 12 to 21 do
        ignore (game day 2 3 (if day = 12 then 5 else -5))
      done;
      let hidden = game ~revealed:Value.Null 22 2 1 25 in
      let postseason = game ~slot:"E-7-8" 1 2 1 25 in
      let line game player team minutes dnp values =
        Seed.Sql.run db
          ~params:
            ([
               Value.Int game;
               Value.Text player;
               Value.Int team;
               Value.Int minutes;
               (match dnp with
               | Some reason -> Value.Text reason
               | None -> Value.Null);
             ]
            @ List.map (fun value -> Value.Int value) values)
          {|INSERT INTO BoxScoreLine(gameId,playerId,teamId,minutes,dnpReason,points,
              rebounds,offensiveRebounds,defensiveRebounds,assists,steals,blocks,turnovers,fouls,
              fieldGoalsMade,fieldGoalsAttempted,threesMade,threesAttempted,freeThrowsMade,freeThrowsAttempted,plusMinus)
            VALUES(?,(SELECT id FROM Player WHERE slug=?),?,?,?,?,0,0,0,0,0,0,0,0,?,?,?,?,?,?,0)|}
      in
      List.iter
        (fun player ->
          line first player 2 20 None [ 4; 1; 1; 1; 1; 1; 1 ];
          line second player 1 20 None [ 2; 1; 4; 0; 3; 0; 4 ])
        [ slug_of 1; slug_of 2 ];
      List.iter
        (fun id -> line id (slug_of 3) 1 10 None [ 0; 0; 0; 0; 0; 0; 0 ])
        [ first; second ];
      List.iter
        (fun id -> line id (slug_of 4) 1 30 None [ 40; 20; 20; 0; 0; 0; 0 ])
        [ first; hidden; postseason ];
      line second (slug_of 4) 1 0 (Some "Rest") [ 0; 0; 0; 0; 0; 0; 0 ]);
  let* standings = get "/standings" in
  let east =
    find ~what:"conference"
      (fun conference -> exists (by "team" (s "BOS")) (conference $ "teams"))
      (standings $ "conferences")
    $ "teams"
  in
  same ~what:"leading teams"
    (strs [ "CHI"; "BOS" ])
    (l (List.map (fun row -> row $ "team") (take 2 (list east))));
  let bos = nth east 1 in
  same ~what:"BOS standing"
    (o
       [
         ("team", s "BOS");
         ("seed", i 2);
         ("playoffSeed", null);
         ("wins", i 11);
         ("losses", i 0);
         ("winPct", i 1);
         ("gamesBack", `Float 0.5);
         ("homeWins", i 10);
         ("homeLosses", i 0);
         ("awayWins", i 1);
         ("awayLosses", i 0);
         ("lastTenWins", i 10);
         ("lastTenLosses", i 0);
         ("streak", s "W11");
       ])
    bos;
  let* team = get "/teams/BOS" in
  same ~what:"team standing" bos (team $ "standing");
  same ~what:"division standing"
    (set [ ("gamesBack", i 0) ] bos)
    (find ~what:"division row"
       (by "team" (s "BOS"))
       (l
          (List.concat_map
             (fun d -> list (d $ "teams"))
             (list (standings $ "divisions")))));
  let form team =
    let row = find ~what:"team row" (by "team" (s team)) east in
    l [ row $ "lastTenWins"; row $ "lastTenLosses"; row $ "streak" ]
  in
  same ~what:"BKN form" (l [ i 1; i 9; s "L9" ]) (form "BKN");
  same ~what:"PHI form" (l [ i 0; i 0; null ]) (form "PHI");
  let* () =
    Lwt_list.iter_s
      (fun (stat, value) ->
        let* leaders = get ("/leaders?stat=" ^ stat) in
        int_is ~what:"minGames" 2 (leaders $ "minGames");
        let expected =
          [
            l [ i 1; s (slug_of 1); i 2; `Float value ];
            l [ i 2; s (slug_of 2); i 2; `Float value ];
          ]
          @ if stat = "PTS" then [ l [ i 3; s (slug_of 3); i 2; i 0 ] ] else []
        in
        same ~what:(stat ^ " leaders") (l expected)
          (l
             (map
                (fun row ->
                  l
                    [
                      row $ "rank";
                      row $ "player" $ "slug";
                      row $ "games";
                      row $ "value";
                    ])
                (leaders $ "leaders")));
        Lwt.return_unit)
      [
        ("PTS", 3.);
        ("FG_PCT", 2. /. 5.);
        ("THREE_PCT", 1. /. 4.);
        ("FT_PCT", 1. /. 5.);
      ]
  in
  let* player = get ("/players/" ^ slug_of 1) in
  same ~what:"game log"
    (l [ l [ i 2; s "BOS" ]; l [ i 1; s "BKN" ] ])
    (l
       (map
          (fun row -> l [ row $ "game" $ "day"; row $ "team" ])
          (player $ "gameLog")));
  let* schedule = get "/schedule?stage=REGULAR_SEASON" in
  int_is ~what:"regular season day" 21 (schedule $ "day");
  let* schedule = get "/schedule" in
  int_is ~what:"day" 23 (schedule $ "day");
  let* schedule = get "/schedule?day=23&stage=REGULAR_SEASON" in
  same ~what:"games" (l []) (schedule $ "games");
  Lwt.return_unit
