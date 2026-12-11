let available = false

let missing () =
  Error.unavailable "The simulation engine is not included in this build."

let schedule _ ~season_id:_ = missing ()
let play_in _ ~season_id:_ = missing ()
let playoffs _ ~season_id:_ = missing ()
let lottery _ ~season_id:_ = missing ()
let team_order _ ~season_id:_ = missing ()

let run _ ~season_id:_ ~snapshot_file:_ ~actor_note:_ ~cancelled:_
    (_ : Engine_types.command) : Engine_types.run Lwt.t =
  missing ()
