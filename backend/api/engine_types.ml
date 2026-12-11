type command =
  | Days of int
  | To_deadline
  | To_end
  | Next_game
  | Finish_series of int
  | Finish_round
  | Finish_playoffs

type run = {
  audit_id : int;
  game_ids : int list;
  from_day : int;
  through_day : int;
  cancelled : bool;
}
