open Engine
open Game
open Fixture
module Model = Engine__Basketball
module Model_types = Engine__Domain.Game_types
module Model_rng = Engine__Random_stream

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
       (Model_rng.create 0L) Engine__Domain.Regular_season ~home:true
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
  Model.foul (Model_rng.create 0L) replacement;
  assert_equal 1 team.team_fouls;
  assert (
    List.for_all
      (fun (player : Model.player_state) -> player.fouls = 6)
      replacement.active)

let shooting_fouls () =
  let run deficit seed =
    let home = model_team 1 and away = model_team 2 in
    away.score <- deficit;
    ignore
      (Model.possession (Model_rng.create seed) ~closing:true
         (Model.put_on_court home ~minute:0 ~overtime:false)
         (Model.put_on_court away ~minute:0 ~overtime:false));
    ( sum (fun (p : Model.player_state) -> p.field_goals_attempted) home.roster,
      sum (fun (p : Model.player_state) -> p.free_throws_attempted) home.roster
    )
  in
  assert_equal (0, 2) (run 2 0L);
  assert_equal (0, 3) (run 3 37L)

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
  bounded_draws ();
  rotation_clock ();
  whistle_appearances ();
  shooting_fouls ()
