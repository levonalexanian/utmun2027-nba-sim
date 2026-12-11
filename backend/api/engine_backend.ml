open Db

let unwrap promise =
  let+ result = promise in
  match result with
  | Ok value -> value
  | Error (Engine.Db.Invalid message) -> Error.invalid message
  | Error (Engine.Db.Conflict message) -> Error.conflict message
  | Error (Engine.Db.Database error) -> failwith (Caqti_error.show error)

let schedule db ~season_id =
  unwrap (Engine.Db.prepare_regular_season db ~season_id)

let play_in db ~season_id = unwrap (Engine.Db.prepare_play_in db ~season_id)
let playoffs db ~season_id = unwrap (Engine.Db.prepare_playoffs db ~season_id)
let lottery_odds db ~year = unwrap (Engine.Db.preview_lottery db ~year)
let lottery db ~season_id = unwrap (Engine.Db.run_lottery_plan db ~season_id)

let standings ?conference db ~season_id =
  unwrap (Engine.Db.standings ?conference db ~season_id)

let conference_standings db ~season_id conferences =
  unwrap (Engine.Db.conference_standings db ~season_id conferences)

let seeds db ~season_id = unwrap (Engine.Db.seeds db ~season_id)

let bracket_series db ~season_id =
  unwrap (Engine.Db.bracket_series db ~season_id)

let conference = Engine.conference_name
let stage = Engine.stage_name
let round = Engine.round_name

let preview_regular db ~season_id command =
  unwrap (Engine.Db.preview_regular db ~season_id command)

let run db ~season_id ~snapshot_file ~actor_note ~cancelled ~on_batch command =
  unwrap
    (Engine.Db.run db ~season_id ~snapshot_file ?actor_note ~cancelled ~on_batch
       command)
