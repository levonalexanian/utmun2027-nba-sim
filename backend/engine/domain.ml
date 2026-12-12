type conference = East | West
type stage = Regular_season | Play_in | Playoffs
type round = First_round | Conference_semifinals | Conference_finals | Finals

let team_count = 32
let conference_names = [ (East, "EAST"); (West, "WEST") ]

let stage_names =
  [
    (Regular_season, "REGULAR_SEASON");
    (Play_in, "PLAY_IN");
    (Playoffs, "PLAYOFFS");
  ]

let round_names =
  [
    (First_round, "FIRST_ROUND");
    (Conference_semifinals, "CONFERENCE_SEMIFINALS");
    (Conference_finals, "CONFERENCE_FINALS");
    (Finals, "FINALS");
  ]

let decode names value =
  List.find_map
    (fun (item, name) -> if name = value then Some item else None)
    names

let conference_name value = List.assoc value conference_names
let stage_name value = List.assoc value stage_names
let round_name value = List.assoc value round_names

module Phase = struct
  type t =
    | Expansion_draft
    | Draft_lottery
    | Draft
    | Free_agency
    | Offseason
    | Regular_season
    | Play_in
    | Playoffs
    | Complete

  let sql_names =
    [
      (Expansion_draft, "EXPANSION_DRAFT");
      (Draft_lottery, "DRAFT_LOTTERY");
      (Draft, "DRAFT");
      (Free_agency, "FREE_AGENCY");
      (Offseason, "OFFSEASON");
      (Regular_season, "REGULAR_SEASON");
      (Play_in, "PLAY_IN");
      (Playoffs, "PLAYOFFS");
      (Complete, "COMPLETE");
    ]

  let to_string phase = List.assoc phase sql_names
  let of_string = decode sql_names
  let all = List.map fst sql_names

  let stage : t -> stage option = function
    | Regular_season -> Some (Regular_season : stage)
    | Play_in -> Some (Play_in : stage)
    | Playoffs -> Some (Playoffs : stage)
    | _ -> None
end

type team = {
  id : int;
  abbr : string;
  conference : conference;
  division : string;
}

type scheduled_game = { day : int; home : team; away : team; seed : int64 }

module Game_types = struct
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

  module Player = struct
    type t = {
      player_id : int;
      position : position;
      rating : rating;
      rotation_order : int option;
      starter : bool;
      target_minutes : int option;
      injury : string option;
      recent_minutes : int;
    }
  end

  type player = Player.t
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

  module Lineup = struct
    type t = { team_id : int; players : player list; tactics : tactics }
  end

  type lineup = Lineup.t

  module Box_score = struct
    type t = {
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
  end

  type box_score = Box_score.t

  module Injury = struct
    type t = { player_id : int; description : string; games_out : int }
  end

  type injury = Injury.t

  type game_result = {
    home_score : int;
    away_score : int;
    overtime_periods : int;
    box_scores : box_score list;
    injuries : injury list;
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
end

module Standings_types = struct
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
end

module Postseason_types = struct
  type postseason_game = { slot : string; home_id : int; away_id : int }

  type series = {
    slot : string;
    round : round;
    conference : conference option;
    higher_id : int;
    lower_id : int;
  }
end

module Lottery_types = struct
  type lottery_team = {
    team_id : int;
    conference : conference;
    conference_seed : int;
    playoff_seed : int option;
  }

  type lottery_pick = { team_id : int; slot : int; weight : int }
end

let clamp low high value = max low (min high value)

let unique values =
  List.length (List.sort_uniq compare values) = List.length values
