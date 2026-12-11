type conference = East | West
type stage = Regular_season | Play_in | Playoffs
type round = First_round | Conference_semifinals | Conference_finals | Finals

type team = {
  id : int;
  abbr : string;
  conference : conference;
  division : string;
}

type scheduled_game = { day : int; home : team; away : team; seed : int64 }
type position = PG | SG | SF | PF | C

type rating = {
  offense : int;
  defense : int;
  shooting : int;
  playmaking : int;
  rebounding : int;
  durability : int;
  overall : int;
}

type player = {
  player_id : int;
  position : position;
  rating : rating;
  rotation_order : int option;
  starter : bool;
  target_minutes : int option;
  injury : string option;
  recent_minutes : int;
}

type defensive_focus = Balanced | Perimeter | Interior
type development = General | Shooting | Playmaking | Defense | Rebounding

type tactics = {
  pace : int;
  three_point_emphasis : int;
  defensive_focus : defensive_focus;
  load_management : int;
  development : development;
  coaching : int;
  development_staff : int;
  nutrition : int;
  morale : float;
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

type lineup = { team_id : int; players : player list; tactics : tactics }

type box_score = {
  player_id : int;
  team_id : int;
  starter : bool;
  minutes : int;
  dnp_reason : string option;
  points : int;
  offensive_rebounds : int;
  defensive_rebounds : int;
  assists : int;
  steals : int;
  blocks : int;
  turnovers : int;
  fouls : int;
  field_goals_made : int;
  field_goals_attempted : int;
  threes_made : int;
  threes_attempted : int;
  free_throws_made : int;
  free_throws_attempted : int;
  plus_minus : int;
}

type injury = { player_id : int; description : string; games_out : int }

type game_result = {
  home_score : int;
  away_score : int;
  overtime_periods : int;
  box_scores : box_score list;
  injuries : injury list;
}

type final_score = {
  home_id : int;
  away_id : int;
  home_points : int;
  away_points : int;
}

type standing = {
  team : team;
  rank : int;
  wins : int;
  losses : int;
  conference_wins : int;
  conference_losses : int;
  home_wins : int;
  home_losses : int;
  away_wins : int;
  away_losses : int;
  point_differential : int;
}

type postseason_game = { slot : string; home_id : int; away_id : int }

type series = {
  slot : string;
  round : round;
  conference : conference option;
  higher_id : int;
  lower_id : int;
}

type lottery_team = {
  team_id : int;
  conference_seed : int;
  playoff_seed : int option;
}

type lottery_pick = { team_id : int; slot : int; weight : int }

let clamp low high value = max low (min high value)

let unique values =
  List.length (List.sort_uniq compare values) = List.length values

let rec take count = function
  | item :: rest when count > 0 -> item :: take (count - 1) rest
  | _ -> []

let rec drop count items =
  match items with
  | _ :: rest when count > 0 -> drop (count - 1) rest
  | _ -> items
