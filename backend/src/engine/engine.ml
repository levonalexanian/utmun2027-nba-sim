module Checkpoint_key = Checkpoint_key

let box_counting_fields = Box_fields.counting_names

module Audit_kind = Audit_kind
module Sqlite_path = Sqlite_path
module Game_sql = Game_sql
module Draft_rules = Draft_rules
module Contract = Contract

type conference = Domain.conference = East | West
type stage = Domain.stage = Regular_season | Play_in | Playoffs

type round = Domain.round =
  | First_round
  | Conference_semifinals
  | Conference_finals
  | Finals

let conference_name = Domain.conference_name
let stage_name = Domain.stage_name
let round_name = Domain.round_name
let stages = List.map fst Domain.stage_names

module Phase = Domain.Phase

type team = Domain.team = {
  id : int;
  abbr : string;
  conference : conference;
  division : string;
}

type scheduled_game = Domain.scheduled_game = {
  day : int;
  home : team;
  away : team;
  seed : int64;
}

module Rng = Random_stream

let schedule = Schedule.schedule
let day_of_date = Schedule.day_of_date

module Game = struct
  let lineup_size = Basketball.lineup_size
  let regulation_minutes = Basketball.regulation_minutes

  include Domain.Game_types

  type calibration = Basketball.calibration

  let calibrate = Basketball.calibrate
  let simulate_game = Basketball.simulate_game
end

module Standings = struct
  include Domain.Standings_types

  let standings = Rankings.standings
end

module Lottery = struct
  include Domain.Lottery_types

  let lottery = Postseason.lottery
end

module Postseason = struct
  include Domain.Postseason_types

  let opening_play_in = Postseason.opening_play_in
  let deciding_play_in = Postseason.deciding_play_in
  let bracket = Postseason.bracket
  let higher_seed_hosts = Postseason.higher_seed_hosts
  let play_in_feeders = Postseason.play_in_feeders
  let playoff_feeders = Postseason.playoff_feeders
  let play_in_last_day = Postseason.play_in_last_day
  let play_in_games = Postseason.play_in_games
  let series_games = Postseason.series_games
  let series_spacing = Postseason.series_spacing
  let round_series = Postseason.round_series
  let wins_to_clinch = Postseason.wins_to_clinch
end

module Db = Persistence
