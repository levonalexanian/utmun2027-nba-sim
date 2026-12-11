type conference = East | West
type stage = Regular_season | Play_in | Playoffs
type round = First_round | Conference_semifinals | Conference_finals | Finals

module Phase : sig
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

  val to_string : t -> string
  val of_string : string -> t option
  val stage : t -> stage option
end

type team = {
  id : int;
  abbr : string;
  conference : conference;
  division : string;
}

module Rng : sig
  type t

  type key =
    | Schedule
    | Lottery
    | Regular_game of { day : int; home : string; away : string }
    | Play_in_game of string
    | Playoff_game of { slot : string; number : int }

  val derive : start_year:int -> season_seed:int64 -> key -> int64
  val create : int64 -> t
  val next : t -> int64
  val unit_float : t -> float
end

type scheduled_game = { day : int; home : team; away : team; seed : int64 }

val schedule :
  start_year:int ->
  season_seed:int64 ->
  team list ->
  (scheduled_game list, string) result

val day_of_date : start_year:int -> string -> int option

module Game : sig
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

  module Player : sig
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

  val neutral_tactics : tactics

  module Lineup : sig
    type t = { team_id : int; players : player list; tactics : tactics }
  end

  type lineup = Lineup.t

  module Box_score : sig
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

  module Injury : sig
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

  type calibration

  val calibrate : rating list -> calibration

  val simulate_game :
    calibration:calibration ->
    seed:int64 ->
    stage:stage ->
    home:lineup ->
    away:lineup ->
    (game_result, string) result
end

module Standings : sig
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

  val standings :
    ?conference:conference -> team list -> final_score list -> standing list
end

module Postseason : sig
  type postseason_game = { slot : string; home_id : int; away_id : int }

  type series = {
    slot : string;
    round : round;
    conference : conference option;
    higher_id : int;
    lower_id : int;
  }

  val opening_play_in :
    conference -> int list -> (postseason_game list, string) result

  val deciding_play_in :
    conference ->
    postseason_game list ->
    (string * int) list ->
    (postseason_game option, string) result

  val bracket :
    east:int list ->
    west:int list ->
    league_order:int list ->
    winners:(string * int) list ->
    (series list, string) result

  val higher_seed_hosts : int -> bool
end

module Lottery : sig
  type lottery_team = {
    team_id : int;
    conference : conference;
    conference_seed : int;
    playoff_seed : int option;
  }

  type lottery_pick = { team_id : int; slot : int; weight : int }

  val lottery :
    seed:int64 -> lottery_team list -> (lottery_pick list, string) result
end

module Db : sig
  type connection = (module Caqti_lwt.CONNECTION)

  type error =
    | Invalid of string
    | Conflict of string
    | Database of Caqti_error.t

  exception Transaction_cleanup_failed of string

  val error_message : error -> string

  val standings :
    ?conference:conference ->
    connection ->
    season_id:int ->
    (Standings.standing list, error) result Lwt.t

  module Seed : sig
    type t = {
      team_id : int;
      conference_seed : int option;
      playoff_seed : int option;
    }
  end

  val seeds : connection -> season_id:int -> (Seed.t list, error) result Lwt.t

  module Bracket : sig
    type entry = {
      id : int;
      matchup : Postseason.series;
      winner_team_id : int option;
      revealed : bool;
    }

    type game = {
      id : int;
      day : int;
      home_id : int;
      away_id : int;
      play_in_slot : string option;
      series_id : int option;
      series_game_number : int option;
      score : (int * int) option;
      revealed : bool;
    }

    type t = { series : entry list; games : game list }
  end

  val bracket : connection -> season_id:int -> (Bracket.t, error) result Lwt.t

  val prepare_regular_season :
    connection -> season_id:int -> (int, error) result Lwt.t

  val prepare_play_in :
    connection -> season_id:int -> (unit, error) result Lwt.t

  val prepare_playoffs :
    connection -> season_id:int -> (unit, error) result Lwt.t

  val preview_lottery :
    connection -> year:int -> ((string * int) list, error) result Lwt.t

  val run_lottery :
    connection ->
    season_id:int ->
    (Lottery.lottery_pick list, error) result Lwt.t

  type command =
    | Days of int
    | Through_date of string
    | To_trade_deadline
    | To_regular_season_end
    | Next_game
    | Finish_series of int
    | Finish_round
    | Finish_playoffs

  type completion = {
    stage_completed : bool;
    completed_series_ids : int list;
    completed_rounds : round list;
    season_completed : bool;
    champion_team_id : int option;
  }

  type run = {
    transaction_id : int;
    stage : stage;
    completion : completion option;
    game_ids : int list;
    injuries : int;
    from_day : int;
    through_day : int;
    cancelled : bool;
  }

  val run :
    connection ->
    season_id:int ->
    snapshot_file:string ->
    ?actor_note:string ->
    ?cancelled:(unit -> bool) ->
    command ->
    (run, error) result Lwt.t
end
