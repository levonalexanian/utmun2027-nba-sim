open Domain.Game_types

let counting : (string * (box_score -> int)) list =
  [
    ("points", fun line -> line.points);
    ("rebounds", fun line -> line.offensive_rebounds + line.defensive_rebounds);
    ("offensiveRebounds", fun line -> line.offensive_rebounds);
    ("defensiveRebounds", fun line -> line.defensive_rebounds);
    ("assists", fun line -> line.assists);
    ("steals", fun line -> line.steals);
    ("blocks", fun line -> line.blocks);
    ("turnovers", fun line -> line.turnovers);
    ("fouls", fun line -> line.fouls);
    ("fieldGoalsMade", fun line -> line.field_goals_made);
    ("fieldGoalsAttempted", fun line -> line.field_goals_attempted);
    ("threesMade", fun line -> line.threes_made);
    ("threesAttempted", fun line -> line.threes_attempted);
    ("freeThrowsMade", fun line -> line.free_throws_made);
    ("freeThrowsAttempted", fun line -> line.free_throws_attempted);
  ]

let counting_names = List.map fst counting

type parameter = { game_id : int; line : box_score }
type field = Field : string * 'a Caqti_type.t * (parameter -> 'a) -> field

let fields =
  let open Caqti_type in
  [
    Field ("gameId", int, fun x -> x.game_id);
    Field ("playerId", int, fun x -> x.line.player_id);
    Field ("teamId", int, fun x -> x.line.team_id);
    Field ("isStarter", bool, fun x -> x.line.starter);
    Field ("minutes", float, fun x -> Float.of_int x.line.minutes);
    Field ("dnpReason", option string, fun x -> x.line.dnp_reason);
  ]
  @ List.map
      (fun (name, get) -> Field (name, int, fun x -> get x.line))
      counting
  @ [ Field ("plusMinus", int, fun x -> x.line.plus_minus) ]

let write_only _ = Error "Box score columns are write-only"

let parameter_type =
  let open Caqti_type in
  List.fold_right
    (fun (Field (_, column, get)) tail ->
      custom
        ~encode:(fun row -> Ok (get row, row))
        ~decode:write_only (t2 column tail))
    fields
    (custom ~encode:(fun _ -> Ok ()) ~decode:write_only unit)

let rec parameters count =
  let open Caqti_type in
  if count = 0 then
    custom
      ~encode:(function [] -> Ok () | _ -> Error "Extra box score")
      ~decode:write_only unit
  else
    custom
      ~encode:(function
        | [] -> Error "Missing box score" | row :: rest -> Ok (row, rest))
      ~decode:write_only
      (t2 parameter_type (parameters (count - 1)))

let insert count =
  let names = List.map (fun (Field (name, _, _)) -> name) fields in
  let values = List.map (fun _ -> "?") fields in
  let row = "(" ^ String.concat "," values ^ ")" in
  Printf.sprintf "INSERT INTO BoxScoreLine (%s) VALUES %s"
    (String.concat "," names)
    (String.concat "," (List.init count (fun _ -> row)))
