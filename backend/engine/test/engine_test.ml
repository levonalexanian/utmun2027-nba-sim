open Engine
open Engine.Game
open Engine.Postseason
open Engine.Lottery
open Engine.Standings
open Fixture

let boundaries () =
  for number = 1 to 64 do
    let round = if number <= 32 then 1 else 2 in
    assert_equal round (Draft_rules.round_for_pick number);
    assert_equal number
      (Draft_rules.pick_number ~round ~position:(((number - 1) mod 32) + 1))
  done;
  let open Checkpoint_key in
  let key = generate () in
  assert_equal (Some key) (of_string (to_string key));
  let zeros = String.make 31 '0' in
  assert (Option.is_some (of_string (zeros ^ "a.db")));
  List.iter
    (fun suffix -> assert_equal None (of_string (zeros ^ suffix)))
    [ "A.db"; "g.db"; "/.db"; "0.Db"; ".db"; "00.db" ]

let randomness () =
  let derive = Rng.derive ~start_year:2026 ~season_seed:202627L in
  assert_equal 3792222370585923L (derive Schedule);
  assert_equal 7828579897500485L (derive (Play_in_game "E-7-8"));
  let final number = derive (Playoff_game { slot = "FINALS"; number }) in
  assert_equal 5613107829641546L (final 7);
  assert (final 6 <> final 7);
  let lottery = derive Lottery in
  assert_equal 7326101986014022L lottery;
  assert_equal 0x30a2cb484e5ed522L (Rng.next (Rng.create lottery));
  let game = derive (Regular_game { day = 1; home = "LAL"; away = "BOS" }) in
  assert_equal 5201312226961292L game;
  assert_equal 0x35dc35a1b3d68523L (Rng.next (Rng.create game));
  List.iter
    (fun (home, away) ->
      match derive (Regular_game { day = 1; home; away }) with
      | exception Invalid_argument _ -> ()
      | _ -> failwith "Expected a malformed seed key to be rejected")
    [ ("A|B", "C"); ("A", "B|C"); ("", "C") ];
  let stream = Rng.create 0L in
  assert_equal 0xe220a8397b1dcdafL (Rng.next stream);
  assert_equal 0x6e789e6aa1b965f4L (Rng.next stream);
  assert_equal 0x06c45d188009454fL (Rng.next stream);
  for _ = 1 to 1000 do
    let sampled = Rng.unit_float stream in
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
  let check_schedule season_seed games =
    let check condition message =
      if not condition then
        failwith (Printf.sprintf "Schedule seed %Ld: %s" season_seed message)
    in
    check (List.length games = 1312) "wrong game total";
    let daily = Array.make 165 0 in
    let counts = Array.make_matrix 32 32 0 in
    let visits = Hashtbl.create 2624 in
    List.iter
      (fun ({ day; home; away; seed } : scheduled_game) ->
        check (day >= 1 && day <= 164) (Printf.sprintf "invalid day %d" day);
        daily.(day) <- daily.(day) + 1;
        counts.(home.id - 1).(away.id - 1) <-
          counts.(home.id - 1).(away.id - 1) + 1;
        List.iter
          (fun (team : team) ->
            let key = (team.id, day) in
            check
              (not (Hashtbl.mem visits key))
              (Printf.sprintf "%s plays twice on day %d" team.abbr day);
            Hashtbl.add visits key ())
          [ home; away ];
        let expected =
          Rng.derive ~start_year:2026 ~season_seed
            (Regular_game { day; home = home.abbr; away = away.abbr })
        in
        check (seed = expected)
          (Printf.sprintf "wrong seed for %s vs %s on day %d" home.abbr
             away.abbr day))
      games;
    Array.iteri
      (fun day count ->
        check
          (count = if day = 0 then 0 else 8)
          (Printf.sprintf "wrong game count on day %d" day))
      daily;
    List.iter
      (fun (team : team) ->
        let i = team.id - 1 in
        let venues =
          List.filter_map
            (fun (g : scheduled_game) ->
              if g.home.id = team.id then Some true
              else if g.away.id = team.id then Some false
              else None)
            games
        in
        let homes = List.take 41 venues |> List.filter Fun.id |> List.length in
        check (homes = 20 || homes = 21) (team.abbr ^ " unbalanced half");
        let rec streak previous length = function
          | [] -> ()
          | v :: vs ->
              let n = if v = previous then length + 1 else 1 in
              check (n <= 4) (team.abbr ^ " venue streak");
              streak v n vs
        in
        streak false 0 venues;
        check
          (Array.fold_left ( + ) 0 counts.(i) = 41)
          (team.abbr ^ " home total");
        check
          (Array.fold_left (fun total row -> total + row.(i)) 0 counts = 41)
          (team.abbr ^ " away total");
        List.iter
          (fun (opponent : team) ->
            let j = opponent.id - 1 in
            let home, away = (counts.(i).(j), counts.(j).(i)) in
            let valid =
              if i = j then home = 0 && away = 0
              else if team.conference <> opponent.conference then
                home = 1 && away = 1
              else
                (home = 2 && away = 2)
                || team.division <> opponent.division
                   && home >= 1 && away >= 1
                   && home + away = 3
            in
            check valid
              (Printf.sprintf "wrong venue split %s vs %s (%d,%d)" team.abbr
                 opponent.abbr home away))
          Fixture.teams)
      Fixture.teams
  in
  check_schedule 202627L games;
  List.iter
    (fun season_seed ->
      let other =
        unwrap (schedule ~start_year:2026 ~season_seed Fixture.teams)
      in
      let dates =
        List.map (fun (g : scheduled_game) -> (g.day, g.home.id, g.away.id))
      in
      assert (dates other <> dates games);
      check_schedule season_seed other)
    [ 11L; 54L; 202728L ];
  List.iter
    (fun abbr ->
      let teams =
        List.mapi
          (fun index (team : team) ->
            if index = 0 then { team with abbr } else team)
          Fixture.teams
      in
      assert (Result.is_error (schedule ~start_year:2026 ~season_seed:0L teams)))
    [ ""; "A|B" ];
  let identity =
    List.map
      (fun ({ day; home; away; seed } : scheduled_game) ->
        Printf.sprintf "%d:%s:%s:%Ld" day home.abbr away.abbr seed)
      games
    |> String.concat "|" |> Digest.string |> Digest.to_hex
  in
  assert (identity = "6119fc44a80099778e9da8989ebefd81");
  assert_equal (Some 1) (day_of_date ~start_year:2026 "2026-10-20");
  assert_equal (Some 164) (day_of_date ~start_year:2026 "2027-04-01");
  assert_equal (Some 133) (day_of_date ~start_year:2027 "2028-02-29");
  assert_equal None (day_of_date ~start_year:2026 "2027-02-29");
  assert_equal None (day_of_date ~start_year:2026 "2026-10-19");
  assert_equal None (day_of_date ~start_year:2026 "2027-2-09")

let phases () =
  let open Phase in
  List.iter
    (fun phase -> assert_equal (Some phase) (of_string (to_string phase)))
    [
      Expansion_draft;
      Draft_lottery;
      Draft;
      Free_agency;
      Offseason;
      Regular_season;
      Play_in;
      Playoffs;
      Complete;
    ];
  assert_equal None (of_string "INVALID")

let check_box ~(home : lineup) ~(away : lineup) (result : game_result) =
  assert (result.home_score <> result.away_score);
  let check (lineup : lineup) score other_score =
    let rows =
      List.filter
        (fun (line : box_score) -> line.team_id = lineup.team_id)
        result.box_scores
    in
    assert_equal
      (List.sort Int.compare
         (List.map (fun (p : player) -> p.player_id) lineup.players))
      (List.sort Int.compare
         (List.map (fun (p : box_score) -> p.player_id) rows));
    let opposing =
      List.filter
        (fun (row : box_score) -> row.team_id <> lineup.team_id)
        result.box_scores
    in
    assert (
      sum (fun (r : box_score) -> r.assists) rows
      <= sum (fun (r : box_score) -> r.field_goals_made) rows);
    assert (
      sum (fun (r : box_score) -> r.steals) rows
      <= sum (fun (r : box_score) -> r.turnovers) opposing);
    assert (
      sum (fun (r : box_score) -> r.blocks) rows
      <= sum
           (fun (r : box_score) -> r.field_goals_attempted - r.field_goals_made)
           opposing);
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
          List.iter (assert_equal 0)
            [
              line.points;
              line.offensive_rebounds;
              line.defensive_rebounds;
              line.assists;
              line.steals;
              line.blocks;
              line.turnovers;
              line.fouls;
              line.field_goals_made;
              line.field_goals_attempted;
              line.threes_made;
              line.threes_attempted;
              line.free_throws_made;
              line.free_throws_attempted;
              line.plus_minus;
            ];
          assert (not line.starter))
        else assert_equal None line.dnp_reason)
      rows
  in
  assert_equal
    (List.length home.players + List.length away.players)
    (List.length result.box_scores);
  check home result.home_score result.away_score;
  check away result.away_score result.home_score

let starter_ids (lineup : lineup) result =
  List.filter_map
    (fun (row : box_score) ->
      if row.team_id = lineup.team_id && row.starter then Some row.player_id
      else None)
    result.box_scores

let ids players = List.map (fun (player : player) -> player.player_id) players

let calibration =
  Fixture.teams
  |> List.concat_map (fun team ->
      (Fixture.lineup team).players
      |> List.map (fun (player : player) -> player.rating))
  |> calibrate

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
    unwrap (simulate_game ~calibration ~seed ~stage:Regular_season ~home ~away)
  in
  let first = run 72362L in
  assert_equal first (run 72362L);
  assert (first <> run 72363L);
  assert_equal first
    (unwrap
       (simulate_game ~calibration ~seed:72362L ~stage:Regular_season
          ~home:{ home with players = List.rev players }
          ~away));
  let reason index =
    (List.find
       (fun (line : box_score) ->
         line.player_id = (List.nth home.players index).player_id)
       first.box_scores)
      .dnp_reason
  in
  assert_equal (Some "Sprain") (reason 0);
  assert_equal (Some "Rest") (reason 1);
  assert (
    List.for_all
      (fun (injury : injury) ->
        not (List.mem injury.player_id (ids (List.take 2 home.players))))
      first.injuries);
  assert_equal
    (ids (List.take 5 (List.drop 2 home.players)))
    (starter_ids home first);
  assert_equal (ids (List.take 5 away.players)) (starter_ids away first);
  let high_minutes_reserve =
    {
      away with
      players =
        List.mapi
          (fun i (player : player) ->
            if i < 6 then
              { player with target_minutes = Some (if i < 5 then 1 else 48) }
            else player)
          away.players;
    }
  in
  let high_minutes_game =
    unwrap
      (simulate_game ~calibration ~seed:4L ~stage:Regular_season
         ~home:high_minutes_reserve ~away:home)
  in
  assert_equal
    (ids (List.take 5 away.players))
    (starter_ids high_minutes_reserve high_minutes_game);
  check_box ~home:high_minutes_reserve ~away:home high_minutes_game;
  let minutes game (player : player) =
    (List.find
       (fun (row : box_score) -> row.player_id = player.player_id)
       game.box_scores)
      .minutes
  in
  let reserve = minutes high_minutes_game (List.nth away.players 5) in
  assert (
    List.for_all
      (fun p -> minutes high_minutes_game p < reserve)
      (List.take 5 away.players));
  let configured f = { away with players = List.mapi f away.players } in
  List.iter
    (fun target ->
      let invalid =
        configured (fun i p ->
            if i = 11 then { p with target_minutes = Some target } else p)
      in
      assert (
        Result.is_error
          (simulate_game ~calibration ~seed:0L ~stage:Regular_season
             ~home:invalid ~away:home)))
    [ -1; 49 ];
  let simulate ?(stage = Regular_season) home_lineup =
    unwrap
      (simulate_game ~calibration ~seed:0L ~stage ~home:home_lineup ~away:home)
  in
  let full =
    configured (fun i p ->
        if i < 5 then { p with target_minutes = Some 48 } else p)
  in
  let result = simulate full in
  assert_equal 0 result.overtime_periods;
  List.iteri
    (fun i p -> assert_equal (if i < 5 then 48 else 0) (minutes result p))
    full.players;
  let extra =
    configured (fun i p ->
        if i = 11 then { p with target_minutes = Some 18 } else p)
  in
  List.iter
    (fun stage ->
      assert_equal 18
        (minutes (simulate ~stage extra) (List.nth extra.players 11)))
    [ Regular_season; Play_in; Playoffs ];
  let reordered =
    configured (fun i p ->
        {
          p with
          starter = (i > 0 && i < 5) || i = 10;
          rotation_order = Some (if i = 11 then 1 else i + 2);
        })
  in
  List.iter
    (fun scratched ->
      let players =
        List.mapi
          (fun i (p : player) ->
            if i = 1 && scratched then { p with injury = Some "Out" } else p)
          reordered.players
      in
      let expected =
        List.map (List.nth players)
          (if scratched then [ 2; 3; 4; 10; 11 ] else [ 1; 2; 3; 4; 10 ])
        |> ids
      in
      List.iter
        (fun players ->
          assert_equal expected
            (starter_ids reordered (simulate { reordered with players })))
        [ players; List.rev players ])
    [ false; true ];
  check_box ~home ~away first;
  let overtime_seed = 3L in
  let extra = run overtime_seed in
  assert (extra.overtime_periods > 0);
  check_box ~home ~away extra;
  assert (
    Result.is_error
      (simulate_game ~calibration ~seed:1L ~stage:Playoffs
         ~home:{ home with players = List.take 4 players }
         ~away));
  List.iter
    (fun invalid ->
      assert (
        Result.is_error
          (simulate_game ~calibration ~seed:1L ~stage:Playoffs ~home:invalid
             ~away)))
    [
      { home with team_id = away.team_id };
      { home with players = List.hd players :: players };
      { home with players = List.hd away.players :: players };
      { home with players = List.take 5 players };
    ];
  let regular =
    unwrap
      (simulate_game ~calibration ~seed:1L ~stage:Regular_season ~home ~away)
  in
  let playoff =
    unwrap (simulate_game ~calibration ~seed:1L ~stage:Playoffs ~home ~away)
  in
  let played result =
    List.length
      (List.filter
         (fun (line : box_score) ->
           line.team_id = away.team_id && line.minutes > 0)
         result.box_scores)
  in
  let play_in =
    unwrap (simulate_game ~calibration ~seed:1L ~stage:Play_in ~home ~away)
  in
  assert_equal [ 10; 8; 8 ] (List.map played [ regular; play_in; playoff ])

let rankings () =
  let a = Fixture.team 0
  and b = Fixture.team 1
  and c = Fixture.team 2
  and d = Fixture.team 16 in
  let game home away home_points away_points : final_score =
    { home_id = home.id; away_id = away.id; home_points; away_points }
  in
  let scores = [ game b a 101 100; game a c 131 100; game c b 120 100 ] in
  let ranked scores =
    standings ~conference:East [ a; b; c; d ] scores
    |> List.map (fun (row : standing) -> row.team.id)
  in
  assert_equal [ a.id; c.id; b.id ] (ranked scores);
  assert_equal [ b.id; a.id; c.id ]
    (ranked [ game b a 101 100; game a c 120 80; game d b 120 80 ]);
  assert_equal [ a.id; b.id; c.id ]
    (ranked
       [
         game a b 101 100;
         game a c 101 100;
         game b c 101 100;
         game d a 120 80;
         game d a 120 80;
         game b d 120 80;
         game d b 120 80;
         game c d 120 80;
         game c d 120 80;
       ]);
  let check teams games expected =
    let rows = standings ~conference:East teams games in
    assert_equal
      (List.mapi (fun i team -> (i + 1, team.id)) expected)
      (List.map (fun row -> (row.rank, row.team.id)) rows)
  in
  check [ c; b; a ] [] [ a; b; c ];
  check [ c; b; a ] [ game b a 100 99 ] [ b; c; a ];
  check [ a; b; c; d ]
    [ game c a 101 100; game a d 130 70; game b c 101 100; game d b 130 70 ]
    [ b; c; a ];
  check [ a; b; d ]
    [
      game a d 110 100;
      game d a 101 100;
      game a d 101 100;
      game d a 101 100;
      game b d 106 100;
      game d b 101 100;
    ]
    [ b; a ];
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
  List.iter
    (fun (upper, lower) ->
      let winners = [ ("E-7-8", upper); ("E-9-10", lower) ] in
      assert_equal
        (Some
           ({
              slot = "E-8-SEED";
              home_id = (if upper = 7 then 8 else 7);
              away_id = lower;
            }
             : postseason_game))
        (unwrap (deciding_play_in East play_in winners)))
    [ (7, 9); (7, 10); (8, 9); (8, 10) ];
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
  List.iter
    (fun (games, winners) ->
      assert (Result.is_error (deciding_play_in East games winners)))
    [
      (play_in, [ ("E-7-8", 1) ]);
      (play_in, [ ("E-7-8", 8); ("E-7-8", 7) ]);
      (List.hd play_in :: play_in, []);
    ];
  let league_order = west @ east in
  let start =
    bracket
      ~east:[ 1; 2; 3; 4; 5; 6; 8; 10 ]
      ~west:(List.take 8 west) ~league_order
  in
  let initial = unwrap (start ~winners:[]) in
  assert_equal 8 (List.length initial);
  assert_equal
    [
      ("E-1-8", 1, 10);
      ("E-4-5", 4, 5);
      ("E-2-7", 2, 8);
      ("E-3-6", 3, 6);
      ("W-1-8", 17, 24);
      ("W-4-5", 20, 21);
      ("W-2-7", 18, 23);
      ("W-3-6", 19, 22);
    ]
    (List.map (fun (s : series) -> (s.slot, s.higher_id, s.lower_id)) initial);
  List.iter
    (fun winners -> assert (Result.is_error (start ~winners)))
    [
      [ ("E-1-8", 2) ];
      [ ("E-1-8", 1); ("E-SF1", 1) ];
      [ ("E-1-8", 1); ("E-1-8", 1) ];
      [ ("MISSING", 2) ];
    ];
  let partial = unwrap (start ~winners:[ ("E-1-8", 1); ("E-4-5", 4) ]) in
  assert_equal [ "E-SF1" ]
    (List.drop 8 partial |> List.map (fun (s : series) -> s.slot));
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
  assert_equal (None, 17, 2) (final.conference, final.higher_id, final.lower_id);
  let east_first =
    unwrap
      (bracket
         ~east:[ 1; 2; 3; 4; 5; 6; 8; 10 ]
         ~west:(List.take 8 west) ~league_order:(east @ west) ~winners:picks)
    |> List.find (fun (s : series) -> s.round = Finals)
  in
  assert_equal (2, 17) (east_first.higher_id, east_first.lower_id)

let lottery_fixture () =
  let teams =
    List.init 32 (fun index ->
        let conference_seed = (index mod 16) + 1 in
        let playoff_seed =
          if conference_seed <= 7 then Some conference_seed
          else if conference_seed = 9 then Some 8
          else None
        in
        ({
           team_id = index + 1;
           abbr = (Fixture.team index).abbr;
           conference = (if index < 16 then East else West);
           conference_seed;
           playoff_seed;
         }
          : lottery_team))
    |> List.sort (fun (a : lottery_team) b ->
        compare (b.conference_seed, a.team_id) (a.conference_seed, b.team_id))
  in
  let lottery ~seed worst_first = lottery ~year:2027 ~seed ~worst_first in
  assert (Result.is_error (lottery ~seed:54L (List.drop 1 teams)));
  let bad_conferences =
    List.map
      (fun (team : lottery_team) ->
        match team.team_id with
        | 1 -> { team with conference = West }
        | 18 -> { team with conference = East }
        | _ -> team)
      teams
  in
  assert (Result.is_error (lottery ~seed:54L bad_conferences));
  let picks = unwrap (lottery ~seed:54L teams) in
  assert_equal picks (unwrap (lottery ~seed:54L teams));
  assert_equal 16
    (List.length
       (List.sort_uniq compare
          (List.map (fun (pick : lottery_pick) -> pick.team_id) picks)));
  let drawn =
    List.map (fun (pick : lottery_pick) -> pick.team_id) (List.take 4 picks)
  in
  assert_equal [ 26; 27; 31; 29 ] drawn;
  assert (List.take 4 picks <> List.take 4 (unwrap (lottery ~seed:55L teams)));
  List.iteri
    (fun i (pick : lottery_pick) ->
      assert_equal (i + 1) pick.slot;
      assert (
        List.exists
          (fun (team : lottery_team) ->
            team.team_id = pick.team_id && Option.is_none team.playoff_seed)
          teams))
    picks;
  let expected_remaining =
    let ids =
      List.map (fun (pick : lottery_pick) -> pick.team_id) (List.take 4 picks)
    in
    List.filter_map
      (fun (team : lottery_team) ->
        if Option.is_none team.playoff_seed && not (List.mem team.team_id ids)
        then Some team.team_id
        else None)
      teams
  in
  assert_equal expected_remaining
    (List.map (fun (pick : lottery_pick) -> pick.team_id) (List.drop 4 picks));
  let weight id =
    (List.find (fun (pick : lottery_pick) -> pick.team_id = id) picks).weight
  in
  List.iter (fun id -> assert_equal 1 (weight id)) [ 8; 24 ];
  List.iter (fun id -> assert_equal 2 (weight id)) [ 10; 26; 16; 32; 15 ];
  List.iter (fun id -> assert_equal 3 (weight id)) [ 11; 27; 31 ];
  let east, west =
    List.partition (fun (t : lottery_team) -> t.conference = East) teams
  in
  let skewed = unwrap (lottery ~seed:54L (east @ west)) in
  let order picks =
    List.map (fun (pick : lottery_pick) -> pick.team_id) picks
  in
  let winners = order (List.take 4 skewed) in
  assert_equal
    (List.filter
       (fun id -> not (List.mem id winners))
       [ 16; 15; 14; 13; 12; 11; 10; 8; 32; 31; 30; 29; 28; 27; 26; 24 ])
    (order (List.drop 4 skewed));
  List.iter
    (fun (p : lottery_pick) ->
      if p.team_id mod 16 > 10 || p.team_id mod 16 = 0 then
        assert_equal
          (if List.mem p.team_id [ 16; 15; 14 ] then 2 else 3)
          p.weight)
    skewed;
  let restricted =
    List.map
      (fun (team : lottery_team) ->
        match team.team_id with
        | 16 -> { team with abbr = "UTA" }
        | 32 -> { team with abbr = "WAS" }
        | _ -> team)
      teams
  in
  let washington_drawn = ref false in
  for i = 0 to 127 do
    let picks = unwrap (lottery ~seed:(Int64.of_int i) restricted) in
    let pick id = List.find (fun (p : lottery_pick) -> p.team_id = id) picks in
    assert_equal 6 (pick 16).slot;
    assert ((pick 32).slot >= 2);
    assert_equal 0 (pick 16).weight;
    assert_equal 0 (pick 32).weight;
    if (pick 32).slot <= 4 then washington_drawn := true
  done;
  assert !washington_drawn

let foul_out () =
  let lineup team =
    let home = Fixture.lineup team in
    let players =
      List.take 6 home.players
      |> List.mapi (fun index (player : player) ->
          { player with target_minutes = Some (if index < 5 then 48 else 0) })
    in
    { home with players }
  in
  let home = lineup (Fixture.team 4) and away = lineup (Fixture.team 20) in
  let player_id = (List.nth home.players 5).player_id in
  let foul_out_seed = 0L in
  let run ~home ~away =
    unwrap
      (simulate_game ~calibration ~seed:foul_out_seed ~stage:Regular_season
         ~home ~away)
  in
  let regular = run ~home ~away in
  check_box ~home ~away regular;
  assert_equal 0 regular.overtime_periods;
  let line id result =
    List.find (fun (row : box_score) -> row.player_id = id) result.box_scores
  in
  let disqualified = line (List.nth home.players 4).player_id regular in
  let reserve = line player_id regular in
  assert_equal 6 disqualified.fouls;
  assert (disqualified.minutes < 48 && reserve.minutes > 0);
  assert_equal 48 (disqualified.minutes + reserve.minutes);
  let exhausted = { home with players = List.take 5 home.players } in
  let emergency = run ~home:exhausted ~away in
  check_box ~home:exhausted ~away emergency;
  assert (
    List.exists
      (fun (row : box_score) ->
        row.team_id = home.team_id && row.fouls = 6
        && row.minutes = 48 + (5 * emergency.overtime_periods))
      emergency.box_scores)

let tactic_effects () =
  let home = Fixture.lineup (Fixture.team 4)
  and away = Fixture.lineup (Fixture.team 20) in
  let seeds = List.init 384 Int64.of_int in
  let games ?(away = away) home =
    List.map
      (fun seed ->
        unwrap
          (simulate_game ~calibration ~seed ~stage:Regular_season ~home ~away))
      seeds
  in
  let home_rows games =
    List.concat_map
      (fun result ->
        List.filter
          (fun (row : box_score) -> row.team_id = home.team_id)
          result.box_scores)
      games
  in
  let three_rate games =
    let rows = home_rows games in
    float (sum (fun (row : box_score) -> row.threes_attempted) rows)
    /. float (sum (fun (row : box_score) -> row.field_goals_attempted) rows)
  in
  let shots games =
    sum (fun (row : box_score) -> row.field_goals_attempted) (home_rows games)
  in
  let scoring games = sum (fun game -> game.home_score) games in
  let set tactics = { home with tactics } in
  let with_home = games home in
  let fast = games (set { home.tactics with pace = 2 }) in
  let slow = games (set { home.tactics with pace = -2 }) in
  assert (shots fast - shots slow >= List.length seeds);
  let spaced = games (set { home.tactics with three_point_emphasis = 2 }) in
  assert (three_rate spaced -. three_rate with_home > 0.02);
  let tired_home =
    {
      home with
      players =
        List.map
          (fun (player : player) -> { player with recent_minutes = 100 })
          home.players;
    }
  in
  let tired = games tired_home in
  assert (scoring with_home - scoring tired >= List.length seeds / 2);
  assert (
    scoring with_home
    - sum (fun game -> game.away_score) (games ~away:home away)
    >= List.length seeds / 4);
  let injuries results =
    let ids = ids home.players in
    List.concat_map
      (fun result ->
        let injuries =
          List.filter
            (fun (injury : injury) -> List.mem injury.player_id ids)
            result.injuries
        in
        List.iter
          (fun (injury : injury) ->
            assert (injury.games_out >= 1 && injury.games_out <= 45);
            assert (
              List.exists
                (fun (line : box_score) ->
                  line.player_id = injury.player_id && line.minutes > 0)
                result.box_scores))
          injuries;
        injuries)
      results
  in
  let managed =
    games
      { tired_home with tactics = { home.tactics with load_management = 2 } }
  in
  let nourished =
    games { tired_home with tactics = { home.tactics with nutrition = 10 } }
  in
  let unmanaged = List.length (injuries tired) in
  let normal = List.length (injuries with_home) in
  assert (normal > 0 && unmanaged > normal);
  List.iter
    (fun field -> assert (sum field (home_rows with_home) > 0))
    [
      (fun (r : box_score) -> r.assists);
      (fun r -> r.steals);
      (fun r -> r.turnovers);
    ];
  assert (List.length (injuries managed) * 100 <= unmanaged * 95);
  assert (List.length (injuries nourished) * 100 <= unmanaged * 95)

let staff_bound () =
  let home = Fixture.lineup (Fixture.team 6)
  and away = Fixture.lineup (Fixture.team 20) in
  let efficiency development development_staff =
    let home =
      {
        home with
        tactics = { home.tactics with development; development_staff };
      }
    in
    let rec sample n scored allowed possessions =
      if n = 0 then
        ( 100. *. float scored /. float possessions,
          100. *. float allowed /. float possessions )
      else
        let seed = Int64.of_int n in
        let game =
          unwrap
            (simulate_game ~calibration ~seed ~stage:Regular_season ~home ~away)
        in
        if game.overtime_periods > 0 then
          sample (n - 1) scored allowed possessions
        else
          let module R = Engine__Random_stream in
          let rng = R.create seed in
          ignore (R.unit_float rng);
          ignore (R.unit_float rng);
          let trips = 94 + R.below rng 7 + R.below rng 7 in
          sample (n - 1) (scored + game.home_score)
            (allowed + game.away_score)
            (possessions + trips)
    in
    sample 2000 0 0 0
  in
  List.iter
    (fun plan ->
      let low, against_low = efficiency plan 0 in
      let high, against_high = efficiency plan 10 in
      assert (
        abs_float (high -. low) <= 2.
        && abs_float (against_high -. against_low) <= 2.))
    [ General; Shooting; Playmaking; Defense; Rebounding ]

let pinned_scoring () =
  let lineups = Array.of_list (List.map Fixture.lineup Fixture.teams) in
  let scores =
    [ 202627L; 202728L; 202829L ]
    |> List.concat_map (fun season_seed ->
        let games =
          unwrap (schedule ~start_year:2026 ~season_seed Fixture.teams)
        in
        List.concat_map
          (fun ({ home; away; seed; _ } : scheduled_game) ->
            let result =
              unwrap
                (simulate_game ~calibration ~seed ~stage:Regular_season
                   ~home:lineups.(home.id - 1)
                   ~away:lineups.(away.id - 1))
            in
            [ result.home_score; result.away_score ])
          games)
    |> List.sort Int.compare |> Array.of_list
  in
  let percentile pct = scores.((Array.length scores - 1) * pct / 100) in
  List.iter
    (fun (pct, low, high) ->
      let score = percentile pct in
      if score < low || score > high then
        failwith
          (Printf.sprintf "Pinned score percentile %d was %d, expected %d–%d"
             pct score low high))
    [ (10, 91, 102); (50, 108, 118); (90, 132, 146) ]

let () =
  boundaries ();
  randomness ();
  calendar ();
  phases ();
  game ();
  rankings ();
  postseason ();
  lottery_fixture ();
  foul_out ();
  tactic_effects ();
  staff_bound ();
  pinned_scoring ()
