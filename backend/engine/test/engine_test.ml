open Engine
open Engine.Game
open Engine.Postseason
open Engine.Lottery
open Engine.Standings

let unwrap = function Ok value -> value | Error error -> failwith error
let assert_equal expected actual = assert (actual = expected)

let randomness () =
  let derive = Rng.derive ~start_year:2026 ~season_seed:202627L in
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
              else if team.division = opponent.division then home + away = 4
              else List.mem (home + away) [ 3; 4 ]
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
      assert (other <> games);
      check_schedule season_seed other)
    [ 11L; 54L; 202728L ];
  List.iter
    (fun abbr ->
      let teams =
        List.mapi
          (fun index team -> if index = 0 then { team with abbr } else team)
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
  assert (identity = "14840eddb871b73c4c5ca02d2d9448dd");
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

let sum field rows = List.fold_left (fun acc row -> acc + field row) 0 rows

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
       (fun (line : box_score) -> line.player_id = (home.team_id * 100) + index)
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
  check_box ~home ~away first;
  let overtime_seed = 110L in
  let extra = run overtime_seed in
  assert (extra.overtime_periods > 0);
  check_box ~home ~away extra;
  assert (
    Result.is_error
      (simulate_game ~calibration ~seed:1L ~stage:Playoffs
         ~home:{ home with players = List.take 4 players }
         ~away));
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
  assert (played playoff < played regular)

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
        ({
           team_id = index + 1;
           conference = (if index < 16 then East else West);
           conference_seed;
           playoff_seed;
         }
          : lottery_team))
    |> List.sort (fun (a : lottery_team) b ->
        compare (b.conference_seed, a.team_id) (a.conference_seed, b.team_id))
  in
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
  List.iter (fun id -> assert_equal 3 (weight id)) [ 11; 27; 31 ]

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

module Model = Engine__Basketball
module Model_types = Engine__Domain.Game_types

let model_team ?(rested = false) team_id =
  let rating : Model_types.rating =
    {
      offense = 60;
      defense = 60;
      shooting = 60;
      playmaking = 60;
      rebounding = 60;
      durability = 75;
      overall = 60;
    }
  in
  let players =
    List.init 12 (fun i ->
        ({
           player_id = (team_id * 100) + i;
           position = PG;
           rating;
           rotation_order = Some (i + 1);
           starter = i < 5;
           injury = None;
           recent_minutes = 0;
           target_minutes = (if rested && i = 5 then Some 0 else None);
         }
          : Model_types.player))
  in
  unwrap
    (Model.create_team
       (Model.calibrate [ rating ])
       (Engine__Random_stream.create 0L)
       Regular_season ~home:true
       { team_id; players; tactics = Model_types.neutral_tactics })

let rotation_clock () =
  let team = model_team ~rested:true 1 in
  let opening = Model.put_on_court team ~minute:0 ~overtime:false in
  let disqualified = List.hd opening.active in
  let remaining = disqualified.remaining_ticks in
  let rested = List.nth team.roster 5 and reserve = List.nth team.roster 11 in
  let reserve_budget = Model.ticks_per_minute * 8 in
  reserve.remaining_ticks <- reserve_budget;
  let eligible = List.tl opening.active in
  List.iter
    (fun (player : Model.player_state) ->
      if not (List.memq player opening.active) then player.fouls <- 6)
    team.rotation;
  let before_whistle = 3 in
  Model.elapse ~overtime:false ~ticks:before_whistle opening;
  disqualified.fouls <- 6;
  let replaced = Model.replace_disqualified opening in
  assert_equal (eligible @ [ reserve ]) replaced.active;
  assert (not rested.appeared);
  let after_whistle = Model.ticks_per_minute - before_whistle in
  Model.elapse ~overtime:false ~ticks:after_whistle replaced;
  assert_equal (remaining - before_whistle) disqualified.remaining_ticks;
  assert_equal (reserve_budget - after_whistle) reserve.remaining_ticks;
  assert_equal before_whistle disqualified.ticks;
  assert_equal after_whistle reserve.ticks;
  assert_equal (eligible @ [ reserve ])
    (Model.put_on_court team ~minute:1 ~overtime:false).active

let whistle_appearances () =
  let team = model_team 1 in
  let opening = Model.put_on_court team ~minute:0 ~overtime:false in
  Model.elapse ~overtime:false ~ticks:Model.ticks_per_minute opening;
  let disqualified = List.hd opening.active in
  disqualified.fouls <- 6;
  let replacement = Model.replace_disqualified opening in
  let reserve =
    List.find
      (fun player -> not (List.memq player opening.active))
      replacement.active
  in
  assert_equal 0 reserve.ticks;
  assert (not (Model.participated reserve));
  assert_equal 0 (List.assq reserve (Model.rounded_minutes 5 team.roster));
  reserve.defensive_rebounds <- 1;
  assert (Model.participated reserve);
  assert_equal 1 (List.assq reserve (Model.rounded_minutes 6 team.roster));
  List.iter
    (fun (player : Model.player_state) -> player.fouls <- 6)
    replacement.active;
  Model.foul (Engine__Random_stream.create 0L) replacement;
  assert_equal 1 team.team_fouls;
  assert (
    List.for_all
      (fun (player : Model.player_state) -> player.fouls = 6)
      replacement.active)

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
  assert (shots fast > shots slow);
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
  assert (scoring with_home > scoring tired);
  assert (
    scoring with_home
    > sum (fun game -> game.away_score) (games ~away:home away));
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
  assert (List.length (injuries managed) < unmanaged);
  assert (List.length (injuries nourished) < unmanaged)

let shooting_fouls () =
  let run deficit seed =
    let home = model_team 1 and away = model_team 2 in
    away.score <- deficit;
    ignore
      (Model.possession
         (Engine__Random_stream.create seed)
         ~closing:true
         (Model.put_on_court home ~minute:0 ~overtime:false)
         (Model.put_on_court away ~minute:0 ~overtime:false));
    ( sum (fun (p : Model.player_state) -> p.field_goals_attempted) home.roster,
      sum (fun (p : Model.player_state) -> p.free_throws_attempted) home.roster
    )
  in
  assert_equal (0, 2) (run 2 0L);
  assert_equal (0, 3) (run 3 37L)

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
  randomness ();
  calendar ();
  phases ();
  game ();
  rankings ();
  postseason ();
  lottery_fixture ();
  foul_out ();
  rotation_clock ();
  whistle_appearances ();
  tactic_effects ();
  shooting_fouls ();
  pinned_scoring ()
