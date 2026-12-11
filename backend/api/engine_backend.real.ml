open Db

let available = true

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

let lottery db ~season_id =
  Lwt.map ignore (unwrap (Engine.Db.run_lottery db ~season_id))

let team_order db ~season_id =
  let* candidates =
    rows db
      [ "id"; "abbreviation"; "conference"; "division" ]
      "SELECT * FROM Team" []
  in
  let teams =
    List.map
      (fun row ->
        ({
           id = League.integer "id" row;
           abbr = League.string "abbreviation" row;
           conference =
             (if League.string "conference" row = "EAST" then Engine.East
              else Engine.West);
           division = League.string "division" row;
         }
          : Engine.team))
      candidates
  in
  let+ scores =
    rows db
      [ "homeTeamId"; "awayTeamId"; "homeScore"; "awayScore" ]
      "SELECT * FROM Game WHERE seasonId=? AND stage='REGULAR_SEASON' AND \
       status='FINAL' AND revealedAt IS NOT NULL"
      [ int season_id ]
  in
  let finals =
    List.map
      (fun row ->
        ({
           home_id = League.integer "homeTeamId" row;
           away_id = League.integer "awayTeamId" row;
           home_points = League.integer "homeScore" row;
           away_points = League.integer "awayScore" row;
         }
          : Engine.final_score))
      scores
  in
  Engine.standings teams finals
  |> List.map (fun (standing : Engine.standing) -> standing.team.id)

let run db ~season_id ~snapshot_file ~actor_note ~cancelled command =
  let command =
    match command with
    | Engine_types.Days n -> Engine.Db.Days n
    | To_deadline -> To_trade_deadline
    | To_end -> To_regular_season_end
    | Next_game -> Next_game
    | Finish_series id -> Finish_series id
    | Finish_round -> Finish_round
    | Finish_playoffs -> Finish_playoffs
  in
  let+ run =
    unwrap
      (Engine.Db.run db ~season_id ~snapshot_file ?actor_note ~cancelled command)
  in
  ({
     audit_id = run.transaction_id;
     game_ids = run.game_ids;
     from_day = run.from_day;
     through_day = run.through_day;
     cancelled = run.cancelled;
   }
    : Engine_types.run)
