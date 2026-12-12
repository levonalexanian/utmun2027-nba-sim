open Engine
open Game
open Fixture
module Model = Engine__Basketball
module Model_types = Engine__Domain.Game_types
module Model_rng = Engine__Random_stream

let defaults : Model_types.tactics =
  {
    pace = 0;
    three_point_emphasis = 0;
    defensive_focus = Balanced;
    load_management = 0;
    development = General;
    coaching = 5;
    development_staff = 5;
    nutrition = 5;
    morale = 0.;
  }

let model_team ?(tactics = defaults) ?(stage = Engine__Domain.Regular_season)
    ?(rested = false) team_id =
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
  let fixture = Fixture.lineup (Fixture.team (team_id - 1)) in
  let players =
    List.mapi
      (fun index (player : player) ->
        ({
           player_id = player.player_id;
           position = PG;
           rating;
           rotation_order = player.rotation_order;
           starter = player.starter;
           target_minutes = (if rested && index = 5 then Some 0 else None);
           injury = player.injury;
           recent_minutes = player.recent_minutes;
         }
          : Model_types.player))
      fixture.players
  in
  unwrap
    (Model.create_team
       (Model.calibrate [ rating ])
       (Model_rng.create 0L) stage ~home:true
       { team_id; players; tactics })

let rotation_clock ~emergency () =
  let team = model_team ~rested:true 1 in
  let opening = Model.put_on_court team ~minute:0 ~overtime:false in
  let disqualified = List.hd opening.active in
  let remaining = disqualified.remaining_ticks in
  let rested = List.nth team.roster 5 and reserve = List.nth team.roster 11 in
  let reserve = if emergency then reserve else List.nth team.rotation 5 in
  let reserve_budget = reserve.remaining_ticks in
  assert (if emergency then reserve_budget = 0 else reserve_budget > 0);
  let eligible = List.tl opening.active in
  List.iter
    (fun (player : Model.player_state) ->
      if player != reserve && not (List.memq player opening.active) then
        player.fouls <- 6)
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
  assert_equal (max 0 (reserve_budget - after_whistle)) reserve.remaining_ticks;
  assert_equal before_whistle disqualified.ticks;
  assert_equal after_whistle reserve.ticks;
  assert_equal (eligible @ [ reserve ])
    (Model.put_on_court team ~minute:1 ~overtime:false).active

let whistle_appearances () =
  let team = model_team 1 in
  let opening = Model.put_on_court team ~minute:0 ~overtime:false in
  Model.elapse ~overtime:false ~ticks:(2 * Model.ticks_per_minute) opening;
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
  assert_equal 0 (List.assq reserve (Model.rounded_minutes 10 team.roster));
  reserve.defensive_rebounds <- 1;
  assert (Model.participated reserve);
  let minutes = Model.rounded_minutes 10 team.roster in
  assert_equal 1 (List.assq reserve minutes);
  assert_equal 10 (sum snd minutes);
  assert_equal 9 (sum (fun player -> List.assq player minutes) opening.active);
  List.iter
    (fun (player : Model.player_state) -> player.fouls <- 6)
    replacement.active;
  Model.foul (Model_rng.create 0L) replacement;

  assert (
    List.for_all
      (fun (player : Model.player_state) -> player.fouls = 6)
      replacement.active)

let shooting_fouls () =
  let run deficit seed =
    let home = model_team 1 and away = model_team 2 in
    away.score <- deficit;
    let offense = Model.put_on_court home ~minute:0 ~overtime:false in
    let defense = Model.put_on_court away ~minute:0 ~overtime:false in
    List.iter (fun (p : Model.player_state) -> p.fouls <- 5) defense.active;
    let after =
      Model.possession (Model_rng.create seed) ~closing:true offense defense
    in
    let fouled =
      List.filter (fun (p : Model.player_state) -> p.fouls = 6) defense.active
    in
    assert_equal (if deficit = 2 then 2 else 1) (List.length fouled);
    assert_equal 0 (List.hd fouled).plus_minus;
    assert (not (List.memq (List.hd fouled) after.active));
    let sub =
      List.find (fun p -> not (List.memq p defense.active)) after.active
    in
    assert_equal (-home.score) sub.plus_minus;
    if deficit = 3 then assert_equal 2 home.score;
    ( sum (fun (p : Model.player_state) -> p.field_goals_attempted) home.roster,
      sum (fun (p : Model.player_state) -> p.free_throws_attempted) home.roster
    )
  in
  assert_equal (0, 2) (run 2 0L);
  assert_equal (0, 3) (run 3 37L)

let stints () =
  List.iter
    (fun (stage, expected) ->
      let team = model_team ~stage 1 in
      let previous = ref [] and changes = ref 0 in
      for minute = 0 to 47 do
        let court = Model.put_on_court team ~minute ~overtime:false in
        if minute = 0 || minute >= 44 then
          assert_equal (List.take 5 team.roster) court.active;
        if List.exists (fun p -> not (List.memq p !previous)) court.active then
          incr changes;
        previous := court.active;
        Model.elapse ~overtime:false ~ticks:Model.ticks_per_minute court
      done;
      assert (!changes <= 20);
      assert_equal expected
        (List.map
           (fun (p : Model.player_state) -> p.ticks / Model.ticks_per_minute)
           team.rotation))
    Engine__Domain.
      [
        (Regular_season, [ 35; 34; 33; 31; 30; 23; 20; 15; 11; 8 ]);
        (Playoffs, [ 39; 38; 36; 34; 33; 25; 20; 15 ]);
      ]

let tactics_effects () =
  let open Model_types in
  let opening tactics =
    Model.put_on_court (model_team ~tactics 1) ~minute:0 ~overtime:false
  in
  let shot attack defend three =
    let offense = opening attack in
    Model.shot_probability offense (opening defend) (List.hd offense.active)
      three
  in
  let close a b = assert (abs_float (a -. b) < 1e-9) in
  let baseline = shot defaults defaults false in
  close 0.007 (shot { defaults with morale = 1. } defaults false -. baseline);
  let strong = { defaults with coaching = 10 } in
  close 0.009 (shot strong defaults false -. shot defaults strong false);
  let focused defensive_focus =
    shot defaults { defaults with defensive_focus }
  in
  close 0.022 (focused Interior true -. focused Perimeter true);
  close 0.022 (focused Perimeter false -. focused Interior false);
  List.iter
    (fun development ->
      let skills development_staff =
        let p =
          List.hd
            (opening { defaults with development; development_staff }).active
        in
        [
          (Defense, p.defense);
          (Shooting, p.shooting);
          (Playmaking, p.playmaking);
          (Rebounding, p.rebounding);
        ]
      in
      List.iter2
        (fun (plan, low) (_, high) ->
          close
            (if development = General then 0.02
             else if development = plan then 0.08
             else 0.)
            (high -. low))
        (skills 0) (skills 10))
    [ General; Defense; Shooting; Playmaking; Rebounding ]

let injury_floor () =
  let sample count =
    let team = model_team 1 in
    let roster = List.take count team.roster in
    List.iter
      (fun (p : Model.player_state) ->
        p.ticks <- Model.regulation_ticks;
        p.appeared <- true)
      roster;
    let rng = Model_rng.create 214L in
    assert_equal 2
      (List.length
         (List.filter
            (fun p -> Model.chance rng (Model.injury_risk defaults p))
            roster));
    Model.injuries (Model_rng.create 214L) { team with roster }
  in
  assert_equal [] (sample 5);
  let selected = sample 6 in
  assert_equal 1 (List.length selected);
  assert_equal selected (sample 6)

let bounded_draws () =
  let rng = Model_rng.create 0L in
  assert_equal 3886858653415212 (Model_rng.below rng ((1 lsl 52) + 1));
  assert_equal 0x06c45d188009454fL (Model_rng.next rng);
  assert_equal 0 (Model_rng.below rng 1);
  ignore (Model_rng.below rng (1 lsl 53));
  List.iter
    (fun bound ->
      match Model_rng.below rng bound with
      | exception Invalid_argument _ -> ()
      | _ -> assert false)
    [ 0; (1 lsl 53) + 1 ]

let () =
  injury_floor ();
  bounded_draws ();
  stints ();
  tactics_effects ();
  rotation_clock ~emergency:true ();
  rotation_clock ~emergency:false ();
  whistle_appearances ();
  shooting_fouls ()
