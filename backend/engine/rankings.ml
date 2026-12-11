open Domain
open Domain.Standings_types

let pct (wins, losses) =
  match wins + losses with 0 -> (1, 2) | games -> (wins, games)

let compare_pct left right =
  let left_wins, left_games = pct left
  and right_wins, right_games = pct right in
  Int.compare (left_wins * right_games) (right_wins * left_games)

let record team =
  {
    team;
    rank = 0;
    wins = 0;
    losses = 0;
    conference_wins = 0;
    conference_losses = 0;
    home_wins = 0;
    home_losses = 0;
    away_wins = 0;
    away_losses = 0;
    point_differential = 0;
  }

let register record ~conference ~home margin =
  let win, loss = if margin > 0 then (1, 0) else (0, 1) in
  {
    record with
    wins = record.wins + win;
    losses = record.losses + loss;
    conference_wins = (record.conference_wins + if conference then win else 0);
    conference_losses =
      (record.conference_losses + if conference then loss else 0);
    home_wins = (record.home_wins + if home then win else 0);
    home_losses = (record.home_losses + if home then loss else 0);
    away_wins = (record.away_wins + if home then 0 else win);
    away_losses = (record.away_losses + if home then 0 else loss);
    point_differential = record.point_differential + margin;
  }

let compare_record a b = compare_pct (b.wins, b.losses) (a.wins, a.losses)

let rank_tied meetings teams =
  let records = Hashtbl.create (List.length teams) in
  List.iter
    (fun team ->
      let wins, losses =
        List.fold_left
          (fun (wins, losses) opponent ->
            let results =
              Hashtbl.find_opt meetings (team.team.id, opponent.team.id)
              |> Option.value ~default:(0, 0)
            in
            (wins + fst results, losses + snd results))
          (0, 0) teams
      in
      Hashtbl.replace records team.team.id (wins, losses))
    teams;
  List.sort
    (fun a b ->
      let head_to_head =
        compare_pct
          (Hashtbl.find records b.team.id)
          (Hashtbl.find records a.team.id)
      in
      if head_to_head <> 0 then head_to_head
      else
        let conference =
          compare_pct
            (b.conference_wins, b.conference_losses)
            (a.conference_wins, a.conference_losses)
        in
        if conference <> 0 then conference
        else
          let margin =
            Int.compare
              (b.point_differential * max 1 (a.wins + a.losses))
              (a.point_differential * max 1 (b.wins + b.losses))
          in
          if margin <> 0 then margin else String.compare a.team.abbr b.team.abbr)
    teams

let standings ?conference teams games =
  let records = Hashtbl.create (List.length teams) in
  List.iter (fun team -> Hashtbl.add records team.id (record team)) teams;
  let meetings = Hashtbl.create (List.length teams * 8) in
  let register_meeting from against won =
    let key = (from, against) in
    let wins, losses =
      Hashtbl.find_opt meetings key |> Option.value ~default:(0, 0)
    in
    Hashtbl.replace meetings key
      (wins + Bool.to_int won, losses + Bool.to_int (not won))
  in
  List.iter
    (fun (game : final_score) ->
      match
        ( Hashtbl.find_opt records game.home_id,
          Hashtbl.find_opt records game.away_id )
      with
      | Some home, Some away
        when game.home_id <> game.away_id
             && game.home_points <> game.away_points ->
          let conference = home.team.conference = away.team.conference in
          let margin = game.home_points - game.away_points in
          Hashtbl.replace records game.home_id
            (register home ~conference ~home:true margin);
          Hashtbl.replace records game.away_id
            (register away ~conference ~home:false (-margin));
          register_meeting game.home_id game.away_id (margin > 0);
          register_meeting game.away_id game.home_id (margin < 0)
      | _ -> ())
    games;
  let sorted =
    List.filter_map
      (fun (team : team) ->
        if Option.fold ~none:true ~some:(( = ) team.conference) conference then
          Hashtbl.find_opt records team.id
        else None)
      teams
    |> List.sort compare_record
  in
  let rec tied_with first acc = function
    | row :: rest when compare_record first row = 0 ->
        tied_with first (row :: acc) rest
    | rest -> (List.rev acc, rest)
  in
  let rec resolve = function
    | [] -> []
    | first :: rest ->
        let tied, rest = tied_with first [] rest in
        (match tied with
          | [] -> [ first ]
          | _ -> rank_tied meetings (first :: tied))
        @ resolve rest
  in
  List.mapi (fun index row -> { row with rank = index + 1 }) (resolve sorted)
