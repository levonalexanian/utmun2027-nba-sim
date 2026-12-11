open Engine

let take count items = List.of_seq (Seq.take count (List.to_seq items))
let drop count items = List.of_seq (Seq.drop count (List.to_seq items))
let unwrap = function Ok value -> value | Error error -> failwith error
let assert_equal expected actual = assert (actual = expected)

let assert_between label low high value =
  if value < low || value > high then
    failwith (Printf.sprintf "%s %.3f outside %.3f–%.3f" label value low high)

let randomness () =
  let derive = Random.derive ~start_year:2026 ~season_seed:202627L in
  let lottery = derive Lottery in
  assert_equal 7326101986014022L lottery;
  assert_equal 0x30a2cb484e5ed522L (Random.next (Random.create lottery));
  let game = derive (Regular_game { day = 1; home = "LAL"; away = "BOS" }) in
  assert_equal 5201312226961292L game;
  assert_equal 0x35dc35a1b3d68523L (Random.next (Random.create game));
  let stream = Random.create 0L in
  assert_equal 0xe220a8397b1dcdafL (Random.next stream);
  assert_equal 0x6e789e6aa1b965f4L (Random.next stream);
  assert_equal 0x06c45d188009454fL (Random.next stream);
  for _ = 1 to 1000 do
    let sampled = Random.unit_float stream in
    assert (sampled >= 0. && sampled < 1.)
  done

let schedule_fixture () =
  unwrap (schedule ~start_year:2026 ~season_seed:202627L Fixture.teams)

let calendar () =
  let games = schedule_fixture () in
  let regenerated =
    unwrap
      (schedule ~start_year:2026 ~season_seed:202627L (List.rev Fixture.teams))
  in
  assert_equal games regenerated;
  assert_equal 1312 (List.length games);
  let visits = Hashtbl.create 2624 in
  List.iter
    (fun (game : scheduled_game) ->
      assert (game.day >= 1 && game.day <= 164);
      assert (game.home.id <> game.away.id);
      List.iter
        (fun (team : team) ->
          assert (not (Hashtbl.mem visits (team.id, game.day)));
          Hashtbl.add visits (team.id, game.day) ())
        [ game.home; game.away ];
      assert_equal
        (Random.derive ~start_year:2026 ~season_seed:202627L
           (Regular_game
              { day = game.day; home = game.home.abbr; away = game.away.abbr }))
        game.seed)
    games;
  List.iter
    (fun (team : team) ->
      let home =
        List.filter
          (fun (game : scheduled_game) -> game.home.id = team.id)
          games
      in
      let away =
        List.filter
          (fun (game : scheduled_game) -> game.away.id = team.id)
          games
      in
      assert_equal 41 (List.length home);
      assert_equal 41 (List.length away);
      List.iter
        (fun (opponent : team) ->
          if team.id <> opponent.id then
            let count =
              List.length
                (List.filter
                   (fun (game : scheduled_game) -> game.away.id = opponent.id)
                   home)
              + List.length
                  (List.filter
                     (fun (game : scheduled_game) -> game.home.id = opponent.id)
                     away)
            in
            if team.conference <> opponent.conference then assert_equal 2 count
            else if team.division = opponent.division then assert_equal 4 count
            else assert (count = 3 || count = 4))
        Fixture.teams)
    Fixture.teams;
  assert_equal (Some "2027-04-01") (date_of_day ~start_year:2026 164);
  assert_equal (Some "2028-02-29") (date_of_day ~start_year:2027 133);
  assert_equal None (day_of_date ~start_year:2026 "2027-02-29");
  assert_equal None (day_of_date ~start_year:2026 "2026-10-19");
  assert_equal None (day_of_date ~start_year:2026 "2027-2-09");
  for day = 1 to 170 do
    assert_equal (Some day)
      (Option.bind
         (date_of_day ~start_year:2026 day)
         (day_of_date ~start_year:2026))
  done

let sum field rows = List.fold_left (fun acc row -> acc + field row) 0 rows

let check_box ~home_id ~away_id (result : game_result) =
  assert (result.home_score <> result.away_score);
  let check team_id score other_score =
    let rows =
      List.filter
        (fun (line : box_score) -> line.team_id = team_id)
        result.box_scores
    in
    assert_equal score (sum (fun (line : box_score) -> line.points) rows);
    assert_equal
      (240 + (25 * result.overtime_periods))
      (sum (fun (line : box_score) -> line.minutes) rows);
    assert_equal
      (5 * (score - other_score))
      (sum (fun (line : box_score) -> line.plus_minus) rows);
    assert_equal 5
      (List.length (List.filter (fun (line : box_score) -> line.starter) rows));
    List.iter
      (fun (line : box_score) ->
        assert (line.field_goals_made <= line.field_goals_attempted);
        assert (line.threes_made <= line.field_goals_made);
        assert (line.threes_made <= line.threes_attempted);
        assert (line.threes_attempted <= line.field_goals_attempted);
        assert (
          line.field_goals_made - line.threes_made
          <= line.field_goals_attempted - line.threes_attempted);
        assert (line.free_throws_made <= line.free_throws_attempted);
        assert_equal
          ((2 * line.field_goals_made)
          + line.threes_made + line.free_throws_made)
          line.points;
        assert (line.minutes <= 48 + (5 * result.overtime_periods));
        if line.minutes = 0 then (
          assert (Option.is_some line.dnp_reason);
          assert_equal 0 line.plus_minus;
          assert_equal 0 line.field_goals_attempted;
          assert_equal 0 line.assists;
          assert_equal 0 (line.offensive_rebounds + line.defensive_rebounds);
          assert (not line.starter))
        else assert_equal None line.dnp_reason)
      rows
  in
  check home_id result.home_score result.away_score;
  check away_id result.away_score result.home_score

let game () =
  let home = Fixture.lineup (Fixture.team 4)
  and away = Fixture.lineup (Fixture.team 20) in
  let players =
    match home.players with
    | a :: b :: rest ->
        { a with injury = Some "Sprain" }
        :: { b with target_minutes = Some 0 }
        :: rest
    | _ -> assert false
  in
  let home = { home with players } in
  let run seed =
    unwrap (simulate_game ~seed ~stage:Regular_season ~home ~away)
  in
  let first = run 72362L in
  assert_equal first (run 72362L);
  assert (first <> run 72363L);
  assert_equal first
    (unwrap
       (simulate_game ~seed:72362L ~stage:Regular_season
          ~home:{ home with players = List.rev players }
          ~away));
  let reason index =
    (List.find
       (fun (line : box_score) -> line.player_id = (home.team_id * 100) + index)
       first.box_scores)
      .dnp_reason
  in
  assert_equal (Some "Sprain") (reason 0);
  assert_equal (Some "Rest") (reason 1);
  check_box ~home_id:home.team_id ~away_id:away.team_id first;
  let extra =
    List.init 400 (fun n -> Int64.of_int n)
    |> List.find_map (fun seed ->
        let result = run seed in
        if result.overtime_periods > 0 then Some result else None)
  in
  assert (Option.is_some extra);
  check_box ~home_id:home.team_id ~away_id:away.team_id (Option.get extra);
  assert (
    Result.is_error
      (simulate_game ~seed:1L ~stage:Playoffs
         ~home:{ home with players = take 4 players }
         ~away));
  let regular =
    unwrap (simulate_game ~seed:1L ~stage:Regular_season ~home ~away)
  in
  let playoff = unwrap (simulate_game ~seed:1L ~stage:Playoffs ~home ~away) in
  let played result =
    List.length
      (List.filter
         (fun (line : box_score) ->
           line.team_id = away.team_id && line.minutes > 0)
         result.box_scores)
  in
  assert (played playoff < played regular)

let rankings () =
  let a = Fixture.team 0
  and b = Fixture.team 1
  and c = Fixture.team 2
  and d = Fixture.team 16 in
  let game home away home_points away_points =
    { home_id = home.id; away_id = away.id; home_points; away_points }
  in
  let scores = [ game b a 101 100; game a c 131 100; game c b 120 100 ] in
  let ranked scores =
    standings ~conference:East [ a; b; c; d ] scores
    |> List.map (fun row -> row.team.id)
  in
  assert_equal [ a.id; c.id; b.id ] (ranked scores);
  assert_equal [ b.id; a.id; c.id ]
    (ranked [ game b a 101 100; game a c 120 80; game d b 120 80 ]);
  let row = List.hd (standings ~conference:East [ a; b; c; d ] scores) in
  assert_equal
    (1, 1, 1, 1, 1, 0, 0, 1, 30)
    ( row.wins,
      row.losses,
      row.conference_wins,
      row.conference_losses,
      row.home_wins,
      row.home_losses,
      row.away_wins,
      row.away_losses,
      row.point_differential )

let postseason () =
  let east = List.init 16 (fun index -> index + 1) in
  let west = List.init 16 (fun index -> index + 17) in
  let play_in = unwrap (opening_play_in East east) in
  assert_equal
    [ ("E-7-8", 7, 8); ("E-9-10", 9, 10) ]
    (List.map
       (fun (game : postseason_game) -> (game.slot, game.home_id, game.away_id))
       play_in);
  assert_equal None (unwrap (deciding_play_in East play_in [ ("E-7-8", 8) ]));
  assert_equal
    (Some ({ slot = "E-8-SEED"; home_id = 7; away_id = 10 } : postseason_game))
    (unwrap (deciding_play_in East play_in [ ("E-7-8", 8); ("E-9-10", 10) ]));
  assert (
    Result.is_error
      (deciding_play_in East play_in [ ("E-7-8", 1); ("E-9-10", 10) ]));
  assert_equal
    [ true; true; false; false; true; false; true ]
    (List.init 7 (fun index -> higher_seed_hosts (index + 1)));
  let league_order = west @ east in
  let start =
    bracket ~east:[ 1; 2; 3; 4; 5; 6; 8; 10 ] ~west:(take 8 west) ~league_order
  in
  let initial = unwrap (start ~winners:[]) in
  assert_equal 8 (List.length initial);
  let pick_initial =
    List.map
      (fun (series : series) ->
        ( series.slot,
          if series.slot = "E-1-8" then series.lower_id else series.higher_id ))
      initial
  in
  let semifinals = unwrap (start ~winners:pick_initial) in
  let sf1 =
    List.find (fun (series : series) -> series.slot = "E-SF1") semifinals
  in
  assert_equal (4, 10) (sf1.higher_id, sf1.lower_id);
  let picks =
    pick_initial
    @ List.filter_map
        (fun (series : series) ->
          if series.round = Conference_semifinals then
            Some (series.slot, series.higher_id)
          else None)
        semifinals
  in
  let conference_finals = unwrap (start ~winners:picks) in
  let picks =
    picks
    @ List.filter_map
        (fun (series : series) ->
          if series.round = Conference_finals then
            Some (series.slot, series.higher_id)
          else None)
        conference_finals
  in
  let finals = unwrap (start ~winners:picks) in
  assert_equal 15 (List.length finals);
  let final =
    List.find (fun (series : series) -> series.slot = "FINALS") finals
  in
  assert_equal (None, 17, 2) (final.conference, final.higher_id, final.lower_id)

let lottery_fixture () =
  let teams =
    List.init 32 (fun index ->
        let conference_seed = (index mod 16) + 1 in
        let playoff_seed =
          if conference_seed <= 7 then Some conference_seed
          else if conference_seed = 9 then Some 8
          else None
        in
        ({ team_id = index + 1; conference_seed; playoff_seed } : lottery_team))
    |> List.sort (fun (a : lottery_team) b ->
        compare (b.conference_seed, a.team_id) (a.conference_seed, b.team_id))
  in
  let picks = unwrap (lottery ~seed:54L teams) in
  assert_equal picks (unwrap (lottery ~seed:54L teams));
  assert_equal 16
    (List.length
       (List.sort_uniq compare
          (List.map (fun (pick : lottery_pick) -> pick.team_id) picks)));
  let expected_remaining =
    let ids =
      List.map (fun (pick : lottery_pick) -> pick.team_id) (take 4 picks)
    in
    List.filter_map
      (fun (team : lottery_team) ->
        if Option.is_none team.playoff_seed && not (List.mem team.team_id ids)
        then Some team.team_id
        else None)
      teams
  in
  assert_equal expected_remaining
    (List.map (fun (pick : lottery_pick) -> pick.team_id) (drop 4 picks));
  let weight id =
    (List.find (fun (pick : lottery_pick) -> pick.team_id = id) picks).weight
  in
  List.iter (fun id -> assert_equal 1 (weight id)) [ 8; 24 ];
  List.iter (fun id -> assert_equal 2 (weight id)) [ 10; 26; 16; 32; 15 ];
  List.iter (fun id -> assert_equal 3 (weight id)) [ 11; 27; 31 ]

let season () =
  let schedule = schedule_fixture () in
  let played = Hashtbl.create 384 and injured = Hashtbl.create 384 in
  let totals label =
    let count = ref (0, 0) in
    ( (fun numerator denominator ->
        let value, total = !count in
        count := (value + numerator, total + denominator)),
      fun low high ->
        let value, total = !count in
        let ratio = float value /. float total in
        Printf.printf "%s %.3f\n" label ratio;
        assert_between label low high ratio )
  in
  let ppg, check_ppg = totals "PPG" in
  let fg, check_fg = totals "FG%" and three, check_three = totals "3P%" in
  let ft, check_ft = totals "FT%"
  and fta, check_fta = totals "FTA per team game" in
  let ast, check_ast = totals "AST per team game"
  and reb, check_reb = totals "REB per team game" in
  let tov, check_tov = totals "TOV per team game"
  and ot, check_ot = totals "OT fraction" in
  let stars, check_stars = totals "Star PPG"
  and stars_ast, check_stars_ast = totals "Star APG" in
  let win_rate, check_win_rate = totals "Strong vs average win fraction" in
  let injury_rate, check_injury_rate = totals "New injuries per team game" in
  let lineup day team =
    let lineup = Fixture.lineup team in
    let player (player : player) =
      let recent_minutes =
        Hashtbl.find_opt played player.player_id
        |> Option.value ~default:[]
        |> List.fold_left
             (fun sum (when_played, minutes) ->
               if day - when_played <= 2 then sum + minutes else sum)
             0
      in
      let injury =
        Hashtbl.find_opt injured player.player_id
        |> Option.map (fun (left, description) ->
            if left = 1 then Hashtbl.remove injured player.player_id
            else Hashtbl.replace injured player.player_id (left - 1, description);
            description)
      in
      { player with injury; recent_minutes }
    in
    { lineup with players = List.map player lineup.players }
  in
  List.iter
    (fun (game : scheduled_game) ->
      let home = lineup game.day game.home
      and away = lineup game.day game.away in
      let result =
        unwrap (simulate_game ~seed:game.seed ~stage:Regular_season ~home ~away)
      in
      check_box ~home_id:home.team_id ~away_id:away.team_id result;
      List.iter
        (fun (injury : injury) ->
          Hashtbl.replace injured injury.player_id
            (injury.games_out, injury.description))
        result.injuries;
      List.iter
        (fun (row : box_score) ->
          let old =
            Hashtbl.find_opt played row.player_id |> Option.value ~default:[]
          in
          Hashtbl.replace played row.player_id
            ((game.day, row.minutes)
            :: List.filter (fun (day, _) -> game.day - day <= 2) old);
          fg row.field_goals_made row.field_goals_attempted;
          three row.threes_made row.threes_attempted;
          ft row.free_throws_made row.free_throws_attempted;
          if row.player_id mod 100 = 0 && row.minutes > 0 then (
            stars row.points 1;
            stars_ast row.assists 1))
        result.box_scores;
      ppg (result.home_score + result.away_score) 2;
      fta
        (sum
           (fun (row : box_score) -> row.free_throws_attempted)
           result.box_scores)
        2;
      ast (sum (fun (row : box_score) -> row.assists) result.box_scores) 2;
      reb
        (sum
           (fun (row : box_score) ->
             row.offensive_rebounds + row.defensive_rebounds)
           result.box_scores)
        2;
      tov (sum (fun (row : box_score) -> row.turnovers) result.box_scores) 2;
      ot (if result.overtime_periods > 0 then 1 else 0) 1;
      injury_rate (List.length result.injuries) 2;
      match (Fixture.quality game.home, Fixture.quality game.away) with
      | 6, 0 ->
          win_rate (if result.home_score > result.away_score then 1 else 0) 1
      | 0, 6 ->
          win_rate (if result.away_score > result.home_score then 1 else 0) 1
      | _ -> ())
    schedule;
  check_ppg 105. 125.;
  check_fg 0.44 0.51;
  check_three 0.33 0.40;
  check_ft 0.73 0.83;
  check_fta 18. 27.;
  check_ast 21. 30.;
  check_reb 38. 50.;
  check_tov 10. 17.;
  check_ot 0.01 0.07;
  check_injury_rate 0.075 0.22;
  check_stars 23. 34.;
  check_stars_ast 4. 9.;
  check_win_rate 0.60 0.70

let () =
  randomness ();
  calendar ();
  game ();
  rankings ();
  postseason ();
  lottery_fixture ();
  season ()
