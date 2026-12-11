open Engine
open Engine.Game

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

let player (team : team) index : player =
  let position = [| PG; SG; SF; PF; C |].(index mod 5) in
  let adjustment = quality team in
  let skill values = max 1 (min 99 (values.(index) + adjustment)) in
  let offense = skill [| 86; 69; 64; 61; 62; 61; 58; 55; 54; 52; 49; 47 |] in
  let defense = skill [| 65; 69; 67; 70; 76; 60; 63; 66; 62; 68; 57; 55 |] in
  let shooting = skill [| 79; 71; 66; 61; 52; 66; 65; 60; 55; 49; 57; 55 |] in
  let playmaking = skill [| 84; 66; 62; 56; 51; 65; 62; 51; 50; 48; 54; 50 |] in
  let rebounding = skill [| 44; 48; 57; 66; 82; 47; 49; 58; 66; 72; 54; 52 |] in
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

let lineup team : lineup =
  {
    team_id = team.id;
    players = List.init 12 (player team);
    tactics = neutral_tactics;
  }
