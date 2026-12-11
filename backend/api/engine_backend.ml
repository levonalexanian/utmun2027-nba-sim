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

let lottery db ~season_id =
  Lwt.map ignore (unwrap (Engine.Db.run_lottery db ~season_id))

let standings ?conference db ~season_id =
  unwrap (Engine.Db.standings ?conference db ~season_id)

let seeds db ~season_id = unwrap (Engine.Db.seeds db ~season_id)
let bracket db ~season_id = unwrap (Engine.Db.bracket db ~season_id)
let conference = function Engine.East -> "EAST" | Engine.West -> "WEST"

let stage : Engine.stage -> string = function
  | Regular_season -> "REGULAR_SEASON"
  | Play_in -> "PLAY_IN"
  | Playoffs -> "PLAYOFFS"

let round : Engine.round -> string = function
  | First_round -> "FIRST_ROUND"
  | Conference_semifinals -> "CONFERENCE_SEMIFINALS"
  | Conference_finals -> "CONFERENCE_FINALS"
  | Finals -> "FINALS"

let run db ~season_id ~snapshot_file ~actor_note ~cancelled command =
  unwrap
    (Engine.Db.run db ~season_id ~snapshot_file ?actor_note ~cancelled command)
