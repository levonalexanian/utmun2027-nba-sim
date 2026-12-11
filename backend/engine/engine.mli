(** Deterministic simulation and SQLite commands for the League Office. *)

type conference = East | West
type stage = Regular_season | Play_in | Playoffs
type round = First_round | Conference_semifinals | Conference_finals | Finals

type team = {
  id : int;
  abbr : string;
  conference : conference;
  division : string;
}

module Random : sig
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

val neutral_tactics : tactics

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

val simulate_game :
  seed:int64 ->
  stage:stage ->
  home:lineup ->
  away:lineup ->
  (game_result, string) result
(** Simulate a game with its stored seed. At least five healthy players per team
    are needed. Rebounds are the sum of offensive and defensive rebounds. *)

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
(** Rank by win percentage, record in the tied group, conference win percentage,
    average point differential, and abbreviation. Pass final regular-season
    scores only, filtered for public visibility as appropriate. *)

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
    lists are in playoff seed order. The Finals use regular-season league order
    for home court. *)

val higher_seed_hosts : int -> bool
(** Home-court pattern for game numbers 1 through 7. *)

type lottery_team = {
  team_id : int;
  conference_seed : int;
  playoff_seed : int option;
}

type lottery_pick = { team_id : int; slot : int; weight : int }

val lottery :
  seed:int64 -> lottery_team list -> (lottery_pick list, string) result
(** Supply teams in worst-to-best regular-season order. Draw four slots from the
    sixteen non-playoff teams using the adapted 3-2-1 weights. *)

module Db : sig
  type connection = (module Caqti_lwt.CONNECTION)

  type error =
    | Invalid of string
    | Conflict of string
    | Database of Caqti_error.t

  val error_message : error -> string

  val prepare_regular_season :
    connection -> season_id:int -> (int, error) result Lwt.t
  (** Idempotently insert the complete schedule and return its final day. Call
      inside the office phase-change transaction. *)

  val prepare_play_in :
    connection -> season_id:int -> (unit, error) result Lwt.t
  (** After the regular season, persist the conference seeds and open the
      play-in matchups. Call inside the office phase-change transaction. *)

  val prepare_playoffs :
    connection -> season_id:int -> (unit, error) result Lwt.t
  (** After the play-in, persist playoff seeds and open round one. Call inside
      the office phase-change transaction. *)

  val run_lottery :
    connection -> season_id:int -> (lottery_pick list, error) result Lwt.t
  (** Draw for seasons after the 2026 opening draft, store the seed, weights,
      and 16 hidden slots. Repeated calls return the stored order without
      resetting its reveal count. The caller owns the office transaction. *)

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

  type run = {
    transaction_id : int;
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
      before calling. This command owns its SQLite transaction and records one
      private SIM_RUN. Reuse the snapshot key to retry the same request safely.
      Cancellation is checked at day boundaries and commits any completed days
      with their audit entry. Postseason scores stay hidden until the office
      reveals them. Progression between season phases is an explicit office
      action. *)
end
