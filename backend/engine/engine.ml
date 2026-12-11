type conference = Domain.conference = East | West
type stage = Domain.stage = Regular_season | Play_in | Playoffs

type round = Domain.round =
  | First_round
  | Conference_semifinals
  | Conference_finals
  | Finals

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
let date_of_day = Schedule.date_of_day
let day_of_date = Schedule.day_of_date

module Game = struct
  include Domain.Game_types

  type calibration = Basketball.calibration

  let calibrate = Basketball.calibrate
  let simulate_game = Basketball.simulate_game
end

module Standings = struct
  include Domain.Standings_types

  let standings = Postseason.standings
end

type final_score = Standings.final_score
type standing = Standings.standing

let standings = Standings.standings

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
end

module Db = Persistence
