open Domain
open Store

type command =
  | Days of int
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

type run = {
  transaction_id : int;
  stage : stage;
  completion : completion option;
  game_ids : int list;
  injuries : int;
  from_day : int;
  through_day : int;
  cancelled : bool;
}

type progress = {
  games : int list;
  teams : int list;
  injuries : int;
  checkpoint : int;
  game_days : (int * int) option;
  cancelled : bool;
}

let command_name = function
  | Days count -> Printf.sprintf "days:%d" count
  | Through_date date -> "through-date:" ^ date
  | To_trade_deadline -> "to-trade-deadline"
  | To_regular_season_end -> "to-regular-season-end"
  | Next_game -> "next-game"
  | Finish_series series -> Printf.sprintf "finish-series:%d" series
  | Finish_round -> "finish-round"
  | Finish_playoffs -> "finish-playoffs"

let completion_json completion =
  `Assoc
    [
      ("stageCompleted", `Bool completion.stage_completed);
      ( "completedSeriesIds",
        `List (List.map (fun id -> `Int id) completion.completed_series_ids) );
      ( "completedRounds",
        `List
          (List.map
             (fun round -> `String (round_sql round))
             completion.completed_rounds) );
      ("seasonCompleted", `Bool completion.season_completed);
      ( "championTeamId",
        Option.fold ~none:`Null
          ~some:(fun id -> `Int id)
          completion.champion_team_id );
    ]

let completion_of_json json =
  let open Yojson.Safe.Util in
  match json with
  | `Null -> None
  | record ->
      Some
        {
          stage_completed = member "stageCompleted" record |> to_bool;
          completed_series_ids =
            member "completedSeriesIds" record |> to_list |> List.map to_int;
          completed_rounds =
            member "completedRounds" record
            |> to_list
            |> List.map (fun value -> round_of_sql (to_string value));
          season_completed = member "seasonCompleted" record |> to_bool;
          champion_team_id = member "championTeamId" record |> to_option to_int;
        }

let snapshot_digest key = Digestif.SHA256.(digest_string key |> to_hex)

let remember db (season : season) ~snapshot_file ~actor_note ~command ~stage
    ~completion ~checkpoint progress =
  let* ending = Store.season db season.id in
  let game_ids = List.rev progress.games in
  let from_day, through_day =
    match progress.game_days with
    | Some range -> range
    | None when progress.checkpoint > checkpoint ->
        (checkpoint + 1, progress.checkpoint)
    | None -> (checkpoint, progress.checkpoint)
  in
  let before =
    `Assoc
      [
        ("phase", `String (Phase.to_string season.phase));
        ("day", `Int checkpoint);
        ("command", `String (command_name command));
        ("snapshotDigest", `String (snapshot_digest snapshot_file));
        ("tradeDeadlinePassed", `Bool season.deadline);
      ]
  in
  let after =
    `Assoc
      [
        ("phase", `String (Phase.to_string ending.phase));
        ("day", `Int progress.checkpoint);
        ("fromDay", `Int from_day);
        ("throughDay", `Int through_day);
        ("tradeDeadlinePassed", `Bool ending.deadline);
        ("games", `List (List.map (fun id -> `Int id) game_ids));
        ("injuries", `Int progress.injuries);
        ("cancelled", `Bool progress.cancelled);
        ("completion", completion_json completion);
      ]
  in
  let notes =
    match progress.game_days with
    | Some (first, last) ->
        let count = List.length game_ids in
        let action =
          if progress.cancelled then "Cancelled after simulating"
          else "Simulated"
        in
        let noun = if count = 1 then "game" else "games" in
        if first = last then
          Printf.sprintf "%s %d %s on day %d" action count noun first
        else
          Printf.sprintf "%s %d %s from day %d through day %d" action count noun
            first last
    | None when progress.cancelled && progress.checkpoint = checkpoint ->
        "Cancelled simulation before any games"
    | None ->
        let action =
          if progress.cancelled then "Cancelled simulation after advancing"
          else "Advanced"
        in
        Printf.sprintf "%s to day %d with no scheduled games" action through_day
  in
  let* transaction_id =
    write_audit db
      {
        season_id = season.id;
        kind = Audit_kind.Sim_run;
        summary = notes;
        before = Some before;
        after = Some after;
        sim_day = progress.checkpoint;
        public = false;
        actor = actor_note;
        snapshot = Some snapshot_file;
        player = None;
        trade = None;
        pick = None;
        bid = None;
        expansion = None;
        reverts = None;
        teams = progress.teams;
      }
  in
  ok
    {
      transaction_id;
      stage;
      completion = Some completion;
      game_ids;
      injuries = progress.injuries;
      from_day;
      through_day;
      cancelled = progress.cancelled;
    }

let replay transaction_id command before after =
  let open Yojson.Safe.Util in
  match (before, after) with
  | Some before, Some after -> (
      try
        let before = Yojson.Safe.from_string before
        and after = Yojson.Safe.from_string after in
        if member "command" before |> to_string <> command_name command then
          conflict
            "The snapshot key was already used for a different simulation \
             command"
        else
          let phase = member "phase" before |> to_string |> Phase.of_string in
          match Option.bind phase Phase.stage with
          | None -> conflict "The stored simulation audit has an invalid phase"
          | Some stage ->
              let day field legacy =
                match member field after with
                | `Null -> member "day" legacy |> to_int
                | value -> to_int value
              in
              ok
                {
                  transaction_id;
                  stage;
                  completion = member "completion" after |> completion_of_json;
                  game_ids = member "games" after |> to_list |> List.map to_int;
                  injuries = member "injuries" after |> to_int;
                  from_day = day "fromDay" before;
                  through_day = day "throughDay" after;
                  cancelled = member "cancelled" after |> to_bool;
                }
      with Yojson.Json_error _ | Type_error _ | Invalid_argument _ ->
        conflict "The stored simulation audit is unreadable")
  | _ -> conflict "The stored simulation audit is incomplete"
