open Db

type team_record = {
  team : string;
  conference : string;
  division : string;
  stored_seed : int option;
  playoff_seed : Json.t;
  mutable home_wins : int;
  mutable away_wins : int;
  mutable home_losses : int;
  mutable away_losses : int;
  mutable recent : bool list;
}

let wins r = r.home_wins + r.away_wins
let losses r = r.home_losses + r.away_losses
let total r = wins r + losses r

let pct r =
  if total r = 0 then 0. else float_of_int (wins r) /. float_of_int (total r)

let team_row row =
  {
    team = League.string "team" row;
    conference = League.string "conference" row;
    division = League.string "division" row;
    stored_seed =
      (match Json.get "conferenceSeed" row with `Int n -> Some n | _ -> None);
    playoff_seed = Json.get "playoffSeed" row;
    home_wins = 0;
    away_wins = 0;
    home_losses = 0;
    away_losses = 0;
    recent = [];
  }

let add team won home =
  (match (home, won) with
  | true, true -> team.home_wins <- team.home_wins + 1
  | true, false -> team.home_losses <- team.home_losses + 1
  | false, true -> team.away_wins <- team.away_wins + 1
  | false, false -> team.away_losses <- team.away_losses + 1);
  team.recent <- won :: team.recent

let compare_teams a b =
  match (a.stored_seed, b.stored_seed) with
  | Some a, Some b -> compare a b
  | _ ->
      let order = compare (pct b) (pct a) in
      if order <> 0 then order else String.compare a.team b.team

let streak = function
  | [] -> Json.null
  | newest :: rest ->
      let rec count n = function
        | next :: rest when newest = next -> count (n + 1) rest
        | _ -> n
      in
      Json.string
        (Printf.sprintf "%c%d" (if newest then 'W' else 'L') (count 1 rest))

let row seed leader team =
  let last_ten = League.take 10 team.recent in
  let last_ten_wins = List.length (List.filter Fun.id last_ten) in
  let games_back =
    float_of_int (wins leader - wins team + losses team - losses leader) /. 2.
  in
  Json.(
    obj
      [
        ("team", string team.team);
        ("seed", int seed);
        ("playoffSeed", team.playoff_seed);
        ("wins", int (wins team));
        ("losses", int (losses team));
        ("winPct", if total team = 0 then null else float (pct team));
        ("gamesBack", float games_back);
        ("homeWins", int team.home_wins);
        ("homeLosses", int team.home_losses);
        ("awayWins", int team.away_wins);
        ("awayLosses", int team.away_losses);
        ("lastTenWins", int last_ten_wins);
        ("lastTenLosses", int (List.length last_ten - last_ten_wins));
        ("streak", streak team.recent);
      ])

let data db season =
  let* teams =
    rows db
      [ "team"; "conference"; "division"; "conferenceSeed"; "playoffSeed" ]
      {sql|
        SELECT t.abbreviation AS team, t.conference, t.division, st.conferenceSeed, st.playoffSeed
        FROM Team t LEFT JOIN SeasonTeam st ON st.teamId = t.id AND st.seasonId = ?
      |sql}
      [ int season.League.id ]
  in
  let teams = List.map team_row teams in
  let by_abbr = Hashtbl.create (List.length teams) in
  List.iter (fun team -> Hashtbl.add by_abbr team.team team) teams;
  let+ scores =
    query db
      {sql|
        SELECT json_array(h.abbreviation, a.abbreviation, g.homeScore > g.awayScore)
        FROM Game g JOIN Team h ON h.id = g.homeTeamId JOIN Team a ON a.id = g.awayTeamId
        WHERE g.seasonId = ? AND g.stage = 'REGULAR_SEASON' AND g.status = 'FINAL'
          AND g.revealedAt IS NOT NULL ORDER BY g.day, g.id
      |sql}
      [ int season.id ]
  in
  List.iter
    (function
      | `List [ `String home; `String away; `Int result ] ->
          add (Hashtbl.find by_abbr home) (result = 1) true;
          add (Hashtbl.find by_abbr away) (result = 0) false
      | _ -> assert false)
    scores;
  let group conference =
    teams
    |> List.filter (fun team -> team.conference = conference)
    |> List.sort compare_teams
    |> List.mapi (fun i team -> (i + 1, team))
  in
  List.map (fun conference -> (conference, group conference)) [ "EAST"; "WEST" ]

let group_rows = function
  | [] -> []
  | (_, leader) :: _ as teams ->
      List.map (fun (seed, team) -> row seed leader team) teams

let standings db req =
  let* season = League.find_season db (Input.year req) in
  let+ groups = data db season in
  let conferences =
    List.map
      (fun (conference, teams) ->
        Json.obj
          [
            ("conference", Json.string conference);
            ("teams", Json.list (group_rows teams));
          ])
      groups
  in
  let divisions =
    List.concat_map
      (fun (conference, teams) ->
        List.map
          (fun division ->
            let teams =
              List.filter (fun (_, team) -> team.division = division) teams
            in
            Json.obj
              [
                ("conference", Json.string conference);
                ("division", Json.string division);
                ("teams", Json.list (group_rows teams));
              ])
          (List.map (fun (_, team) -> team.division) teams
          |> List.sort_uniq String.compare))
      groups
  in
  Json.obj
    [
      ("seasonYear", Json.int season.year);
      ("conferences", Json.list conferences);
      ("divisions", Json.list divisions);
    ]

let teams db =
  rows ~booleans:[ "isExpansion" ] db
    ("wins" :: League.team_fields)
    {sql|
      WITH revealed AS (
        SELECT CASE WHEN g.homeScore > g.awayScore THEN g.homeTeamId ELSE g.awayTeamId END AS teamId
        FROM Game g JOIN LeagueSettings l ON l.currentSeasonId = g.seasonId
        WHERE g.stage = 'REGULAR_SEASON' AND g.status = 'FINAL' AND g.revealedAt IS NOT NULL
      ), totals AS (SELECT teamId, COUNT(*) AS wins FROM revealed GROUP BY teamId)
      SELECT t.*, COALESCE(totals.wins, 0) AS wins FROM Team t
      LEFT JOIN totals ON t.id = totals.teamId ORDER BY t.name
    |sql}
    []
