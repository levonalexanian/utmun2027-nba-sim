(** Deterministic simulation and SQLite commands for the League Office. *)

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
  (** Derive a 53-bit v1 seed from the schema's SHA-256 event key. *)

  val create : int64 -> t

  val next : t -> int64
  (** Advance the reference SplitMix64 stream and return its full output. *)

  val unit_float : t -> float
  (** Sample a value at least zero and below one from the high 53 bits of the
      next output. *)
end

type scheduled_game = { day : int; home : team; away : team; seed : int64 }

val schedule :
  start_year:int ->
  season_seed:int64 ->
  team list ->
  (scheduled_game list, string) result
(** Build 1,312 games for two conferences of 16 teams, each with divisions of
    sizes 5, 5 and 6. The output is ordered by day, then matchup. *)

val date_of_day : start_year:int -> int -> string option

val day_of_date : start_year:int -> string -> int option
(** Day 1 is October 20 of the start year. ISO calendar dates and simulated
    regular-season days map independently of the machine's time zone. *)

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
  (** Standardize skill dimensions against the entire league roster, including
      injured and inactive players. Reuse the calibration for each game in the
      same roster state. *)

  val simulate_game :
    calibration:calibration ->
    seed:int64 ->
    stage:stage ->
    home:lineup ->
    away:lineup ->
    (game_result, string) result
  (** Simulate a game with its stored seed. At least five healthy players per
      team are needed. Rebounds are the sum of offensive and defensive rebounds.
  *)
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
  (** Rank by win percentage, record in the tied group, conference win
      percentage, average point differential, and abbreviation. Pass final
      regular-season scores only, filtered for public visibility as appropriate.
  *)
end

type final_score = Standings.final_score
type standing = Standings.standing

val standings :
  ?conference:conference -> team list -> final_score list -> standing list
(** Same ranking as [Standings.standings]. *)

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
  (** Use teams in conference seed order. *)

  val deciding_play_in :
    conference ->
    postseason_game list ->
    (string * int) list ->
    (postseason_game option, string) result
  (** Use the initial matchups and known [(slot, winner_id)] pairs. *)

  val bracket :
    east:int list ->
    west:int list ->
    league_order:int list ->
    winners:(string * int) list ->
    (series list, string) result
  (** Return every series whose teams are known, in bracket order. Conference
      lists are in playoff seed order. The Finals use regular-season league
      order for home court. *)

  val higher_seed_hosts : int -> bool
  (** Home-court pattern for game numbers 1 through 7. *)
end

module Lottery : sig
  type lottery_team = {
    team_id : int;
    conference_seed : int;
    playoff_seed : int option;
  }

  type lottery_pick = { team_id : int; slot : int; weight : int }

  val lottery :
    seed:int64 -> lottery_team list -> (lottery_pick list, string) result
  (** Supply all 32 teams with final postseason seeds in worst-to-best
      regular-season order. Draw slots 1–4 from the 16 non-playoff teams without
      replacement. Slots 5–16 follow the supplied order among remaining teams.
      Each pick's weight is its original ticket count. *)
end

module Db : sig
  type connection = (module Caqti_lwt.CONNECTION)

  type error =
    | Invalid of string
    | Conflict of string
    | Database of Caqti_error.t

  val error_message : error -> string
  val phase : connection -> season_id:int -> (Phase.t, error) result Lwt.t

  val standings :
    ?conference:conference ->
    connection ->
    season_id:int ->
    (Standings.standing list, error) result Lwt.t
  (** Rank teams from revealed regular-season finals. *)

  module Seed : sig
    type t = {
      team_id : int;
      conference_seed : int option;
      playoff_seed : int option;
    }
  end

  val seeds : connection -> season_id:int -> (Seed.t list, error) result Lwt.t
  (** Office data ordered by team ID. Playoff seeds can disclose hidden play-in
      results. Apply the office reveal rules before publishing. *)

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
  (** Office data, including unrevealed scores and winners. Public consumers
      must also gate deciding play-in matchups, later playoff games, and
      downstream series participants on the results that produce them. *)

  val prepare_regular_season :
    connection -> season_id:int -> (int, error) result Lwt.t
  (** Idempotently insert the complete schedule and return its final day. The
      savepoint nests within the office phase-change transaction. *)

  val prepare_play_in :
    connection -> season_id:int -> (unit, error) result Lwt.t
  (** After the regular season, persist the conference seeds and open the
      play-in matchups in a savepoint. *)

  val prepare_playoffs :
    connection -> season_id:int -> (unit, error) result Lwt.t
  (** After the play-in, persist playoff seeds and open round one in a
      savepoint. *)

  val run_lottery :
    connection ->
    season_id:int ->
    (Lottery.lottery_pick list, error) result Lwt.t
  (** Draw for seasons after the 2026 opening draft, store the seed, weights,
      and 16 hidden slots. Repeated calls return the stored order without
      resetting its reveal count. This is office-only data. Revealing slots and
      setting draft pick ownership/order remain office actions. *)

  type command =
    | Days of int
    | Through_day of int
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
  (** IDs and rounds clinched by this command. The Finals winner completes the
      simulated season. The office advances the phase after reveal. *)

  type run = {
    transaction_id : int;
    stage : stage;
    completion : completion option;
        (** Absent only on a replay of a legacy audit entry. *)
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
  (** Hold the office write lock and create the durable pre-action snapshot
      before calling. This command uses a savepoint and records one private
      SIM_RUN. Reuse the snapshot key to retry the same request safely.
      Cancellation is checked at day boundaries. An intentional cancellation
      records an audit entry, including when it precedes the first game. When no
      pending games match the command, return [Conflict] and leave the snapshot
      key available. The office owns phase transitions and reveals. Treat the
      completion and champion fields as office-only data. *)
end
