open Engine
open Engine.Game

let unwrap = function Ok value -> value | Error error -> failwith error

let assert_equal expected actual =
  if expected <> actual then
    failwith
      ("Values differ at "
      ^ Printexc.raw_backtrace_to_string (Printexc.get_callstack 4))

let sum field rows = List.fold_left (fun acc row -> acc + field row) 0 rows

let team index =
  let conference = if index < 16 then East else West in
  let member = index mod 16 in
  let division = if member < 5 then "A" else if member < 10 then "B" else "C" in
  {
    id = index + 1;
    abbr = Printf.sprintf "T%02d" (index + 1);
    conference;
    division;
  }

let teams = List.init 32 team

let quality (team : team) =
  if (team.id - 1) mod 16 < 4 then 6
  else if (team.id - 1) mod 16 >= 12 then -6
  else 0

let baseline =
  [|
    (PG, 86, 65, 79, 84, 44);
    (SG, 69, 69, 71, 66, 48);
    (SF, 64, 67, 66, 62, 57);
    (PF, 61, 70, 61, 56, 66);
    (C, 62, 76, 52, 51, 82);
    (PG, 61, 60, 66, 65, 47);
    (SG, 58, 63, 65, 62, 49);
    (SF, 55, 66, 60, 51, 58);
    (PF, 54, 62, 55, 50, 66);
    (C, 52, 68, 49, 48, 72);
    (PG, 49, 57, 57, 54, 54);
    (SG, 47, 55, 55, 50, 52);
  |]

let player (team : team) index
    (position, offense, defense, shooting, playmaking, rebounding) : player =
  let adjustment = quality team in
  let skill value = max 1 (min 99 (value + adjustment)) in
  let offense = skill offense
  and defense = skill defense
  and shooting = skill shooting
  and playmaking = skill playmaking
  and rebounding = skill rebounding in
  {
    player_id = (team.id * 100) + index;
    position;
    rating =
      {
        offense;
        defense;
        shooting;
        playmaking;
        rebounding;
        durability = 75;
        overall = (offense + defense + shooting) / 3;
      };
    rotation_order = Some (index + 1);
    starter = index < 5;
    target_minutes = None;
    injury = None;
    recent_minutes = 0;
  }

let neutral_tactics =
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

let lineup team : lineup =
  {
    team_id = team.id;
    players = Array.to_list (Array.mapi (player team) baseline);
    tactics = neutral_tactics;
  }
