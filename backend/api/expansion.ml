open Db
open Engine.Phase

let picks_per_team = 12
let total_picks = 2 * picks_per_team
let protected_players = 8
let header_keys = [ "firstTeam"; "protectionsLockedAt"; "completedAt" ]

let header_fields row =
  Json.obj (List.map (fun key -> (key, Json.get key row)) header_keys)

let header db season =
  one db header_keys
    ("SELECT t.abbreviation AS firstTeam,"
    ^ timestamp "d.protectionsLockedAt"
    ^ " AS protectionsLockedAt," ^ timestamp "d.completedAt"
    ^ " AS completedAt FROM ExpansionDraft d"
    ^ " LEFT JOIN Team t ON t.id=d.firstTeamId WHERE d.seasonId=?")
    [ int season.League.id ]

let picks db season ~latest =
  rows db
    [
      "id";
      "pickNumber";
      "fromTeam";
      "toTeam";
      "playerSlug";
      "playerName";
      "pickedAt";
    ]
    ("SELECT e.id,e.pickNumber,f.abbreviation AS fromTeam,t.abbreviation AS \
      toTeam,p.slug AS playerSlug,p.name AS playerName,"
   ^ timestamp "e.pickedAt"
   ^ " AS pickedAt FROM ExpansionPick e JOIN Team f ON f.id=e.fromTeamId"
   ^ " JOIN Team t ON t.id=e.toTeamId JOIN Player p ON p.id=e.playerId WHERE \
      e.seasonId=? ORDER BY e.pickNumber"
    ^ if latest then " DESC LIMIT 1" else "")
    [ int season.League.id ]

let team_on_clock header picked =
  let first =
    match Json.get "firstTeam" header with `String t -> Some t | _ -> None
  in
  if Json.get "protectionsLockedAt" header = Json.null || picked >= total_picks
  then None
  else
    Option.map
      (fun first ->
        if picked mod 2 = 0 then first
        else if first = "SEA" then "LVJ"
        else "SEA")
      first

let eligibility =
  {sql| t.isExpansion=0 AND c.salaryCost<=?
    AND NOT EXISTS (SELECT 1 FROM ExpansionProtection e WHERE e.seasonId=? AND e.playerId=p.id)
    AND NOT EXISTS (SELECT 1 FROM ExpansionPick e WHERE e.seasonId=? AND e.fromTeamId=t.id)
  |sql}

let eligible_args season =
  [ int season.League.max_salary; int season.id; int season.id ]

let eligible_players db season ?slug () =
  let filter, args =
    match slug with
    | None -> ("", [])
    | Some slug -> (" AND p.slug=?", [ text slug ])
  in
  Catalog.player_rows db []
    (" WHERE " ^ eligibility ^ filter ^ " ORDER BY t.abbreviation,p.name,p.id")
    (eligible_args season @ args)

let completion_possible ~first_slots ~second_slots ~first_room ~second_room
    salaries =
  let count = first_slots + second_slots in
  let salaries = List.sort Int.compare salaries |> List.take count in
  if List.length salaries <> count then false
  else
    let total = List.fold_left ( + ) 0 salaries in
    if total > first_room + second_room then false
    else
      let reachable =
        Array.make_matrix (first_slots + 1) (first_room + 1) false
      in
      reachable.(0).(0) <- true;
      List.iter
        (fun salary ->
          for slots = first_slots downto 1 do
            for spent = first_room downto salary do
              if reachable.(slots - 1).(spent - salary) then
                reachable.(slots).(spent) <- true
            done
          done)
        salaries;
      Array.exists Fun.id
        (Array.sub reachable.(first_slots)
           (max 0 (total - second_room))
           (first_room - max 0 (total - second_room) + 1))

let ensure_feasible db season =
  let blocked () =
    Error.conflict ~code:"EXPANSION_INFEASIBLE"
      "These limits and eligible players do not allow both expansion teams to \
       finish with 12 picks."
  in
  if season.League.roster_max < picks_per_team then blocked ();
  let* teams =
    rows db [ "id"; "picks" ]
      {sql| SELECT t.id, COUNT(e.id) AS picks FROM Team t
        LEFT JOIN ExpansionPick e ON e.toTeamId=t.id AND e.seasonId=?
        WHERE t.isExpansion=1 GROUP BY t.id ORDER BY t.id |sql}
      [ int season.id ]
  in
  let* caps = League.caps db season in
  let* salaries =
    query db
      ("SELECT json_quote(MIN(c.salaryCost)) FROM Player p "
     ^ Catalog.player_joins ^ " WHERE " ^ eligibility ^ " GROUP BY t.id")
      (eligible_args season)
  in
  let* state = header db season in
  let remaining =
    List.fold_left (fun n team -> n - League.integer "picks" team) 30 teams
  in
  if
    Json.get "protectionsLockedAt" state <> Json.null
    && List.length salaries < remaining
  then
    Error.conflict ~code:"EXPANSION_INFEASIBLE"
      "Every team yet to lose a player must expose an eligible contract. Check \
       the salary limits.";
  let needs team =
    let picks = League.integer "picks" team in
    let count, spent = List.assoc (League.integer "id" team) caps in
    let slots = picks_per_team - picks in
    let room = season.salary_cap - spent in
    if
      slots < 0
      || count + slots > season.roster_max
      || (slots > 0 && room < slots)
    then blocked ();
    (slots, if slots = 0 then 0 else room)
  in
  match List.map needs teams with
  | [ (first_slots, first_room); (second_slots, second_room) ]
    when completion_possible ~first_slots ~first_room ~second_slots ~second_room
           (List.map Json.as_int salaries) ->
      Lwt.return_unit
  | _ -> blocked ()

let read db season =
  let* header = header db season in
  let* picks = picks db season ~latest:false in
  let* protections =
    rows
      ~json:[ "playerSlugs"; "playerNames" ]
      db
      [ "team"; "playerSlugs"; "playerNames" ]
      {sql|
        SELECT team, json_group_array(slug) FILTER (WHERE slug IS NOT NULL) AS playerSlugs,
          json_group_object(slug,name) FILTER (WHERE slug IS NOT NULL) AS playerNames
        FROM (SELECT t.abbreviation AS team,e.slot,p.slug,p.name FROM Team t
          LEFT JOIN ExpansionProtection e ON e.teamId=t.id AND e.seasonId=?
          LEFT JOIN Player p ON p.id=e.playerId WHERE t.isExpansion=0 ORDER BY t.abbreviation,e.slot)
        GROUP BY team ORDER BY team
      |sql}
      [ int season.id ]
  in
  let+ available =
    if Json.get "completedAt" header <> Json.null then Lwt.return []
    else eligible_players db season ()
  in
  let on_clock = team_on_clock header (List.length picks) in
  Json.extend header
    [
      ("seasonYear", Json.int season.year);
      ("onTheClock", Json.option Json.string on_clock);
      ("protections", Json.list protections);
      ("available", Json.list available);
      ("picks", Json.list picks);
    ]

let header_for_write db season =
  League.demand_phase season [ Expansion_draft ];
  header db season

let replace_protections db season req body =
  let body =
    Input.object_ ~allow_actor:true
      [ "playerSlugs"; "expectedPlayerSlugs" ]
      "body" body
  in
  let* header = header_for_write db season in
  if Json.get "protectionsLockedAt" header <> Json.null then
    Error.conflict "Expansion protections are locked.";
  let team = Input.param_team req in
  let slugs =
    Input.require "playerSlugs"
      (Input.an_array ~max:protected_players Input.slug_field)
      body
    |> Input.unique "playerSlugs"
  in
  if List.length slugs <> protected_players then
    Error.invalid ~field:"playerSlugs" "Protect exactly eight players.";
  let* team_row = League.team db team in
  if League.boolean "isExpansion" team_row then
    Error.conflict "Expansion teams do not submit protections.";
  let team_id = League.integer "id" team_row in
  let* roster = Catalog.roster db team_id in
  let player_id slug =
    match List.find_opt (fun row -> League.string "slug" row = slug) roster with
    | Some row -> League.integer "id" row
    | None ->
        Error.conflict
          ~details:Json.(obj [ ("field", string "playerSlugs") ])
          (slug ^ " is not on the " ^ team ^ " roster.")
  in
  let players = List.map player_id slugs in
  let* before =
    query db
      "SELECT json_quote(p.slug) FROM ExpansionProtection e JOIN Player p ON \
       p.id=e.playerId\n\
      \       WHERE e.seasonId=? AND e.teamId=? ORDER BY e.slot"
      [ int season.id; int team_id ]
  in
  (match
     Input.optional "expectedPlayerSlugs"
       (Input.an_array ~max:protected_players Input.slug_field)
       body
   with
  | Some expected when Json.strings expected <> Json.list before ->
      Error.conflict
        "Protections changed. Review the saved players before editing again."
  | _ -> ());
  if before = List.map Json.string slugs then
    Error.conflict "Those protections are already saved.";
  let* () =
    exec db "DELETE FROM ExpansionProtection WHERE seasonId=? AND teamId=?"
      [ int season.id; int team_id ]
  in
  let* () =
    Lwt_list.iteri_s
      (fun i player ->
        exec db
          "INSERT INTO ExpansionProtection(seasonId,teamId,playerId,slot) \
           VALUES(?,?,?,?)"
          [ int season.id; int team_id; int player; int (i + 1) ])
      players
  in
  let+ after = read db season in
  Office.change ~kind:Expansion_selection ~teams:[ team_id ]
    ~summary:("Updated " ^ team ^ " expansion protections.")
    ~before:(Json.list before) ~after:(Json.strings slugs) after

let lock db season _req body =
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* current = header_for_write db season in
  if Json.get "protectionsLockedAt" current <> Json.null then
    Error.conflict "Expansion protections are already locked.";
  let* incomplete =
    query db
      ({sql|
        SELECT json_quote(legacy.abbreviation) FROM Team legacy WHERE legacy.isExpansion=0 AND
          (? <> (SELECT COUNT(*) FROM ExpansionProtection e
                 JOIN RosterSpot r ON r.playerId=e.playerId AND r.teamId=e.teamId
                 WHERE e.seasonId=? AND e.teamId=legacy.id)
           OR NOT EXISTS (SELECT 1 FROM Player p |sql}
     ^ Catalog.player_joins ^ " WHERE t.id=legacy.id AND " ^ eligibility
     ^ ")) ORDER BY legacy.abbreviation")
      ([ int protected_players; int season.id ] @ eligible_args season)
  in
  if incomplete <> [] then
    Error.conflict
      ~details:(Json.obj [ ("teams", Json.list incomplete) ])
      "Every existing team must protect eight current players and leave one \
       eligible player unprotected.";
  let* () = ensure_feasible db season in
  let* () =
    exec db
      ("UPDATE ExpansionDraft SET protectionsLockedAt=" ^ now
     ^ " WHERE seasonId=?")
      [ int season.id ]
  in
  let+ after = read db season in
  Office.change ~kind:Expansion_selection
    ~summary:"Locked expansion protections." ~before:current
    ~after:(header_fields after) after

let toss db season _req body =
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* current = header_for_write db season in
  if Json.get "protectionsLockedAt" current = Json.null then
    Error.conflict "Lock expansion protections first.";
  if Json.get "firstTeam" current <> Json.null then
    Error.conflict "The coin toss has already set the first team.";
  let winner =
    if Random.State.(bool (make_self_init ())) then "SEA" else "LVJ"
  in
  let* team = League.team_id db winner in
  let* () =
    exec db "UPDATE ExpansionDraft SET firstTeamId=? WHERE seasonId=?"
      [ int team; int season.id ]
  in
  let+ after = read db season in
  Office.change ~kind:Expansion_selection ~teams:[ team ]
    ~summary:(winner ^ " won the expansion coin toss.")
    ~before:current ~after:(header_fields after) after

let select db season _req body =
  let body =
    Input.object_ ~allow_actor:true [ "team"; "playerSlug" ] "body" body
  in
  let team = Input.require "team" (Input.enum_field [ "SEA"; "LVJ" ]) body in
  let slug = Input.require "playerSlug" Input.slug_field body in
  let* before = header_for_write db season in
  if Json.get "protectionsLockedAt" before = Json.null then
    Error.conflict "Lock expansion protections first.";
  let* picked =
    scalar_int db "SELECT COUNT(*) AS value FROM ExpansionPick WHERE seasonId=?"
      [ int season.id ]
  in
  if team_on_clock before picked <> Some team then
    Error.conflict
      ~details:Json.(obj [ ("field", string "team") ])
      "That expansion team is not on the clock.";
  let* eligible = eligible_players db season ~slug () in
  let choice =
    match eligible with
    | [ player ] -> player
    | _ ->
        Error.conflict
          ~details:Json.(obj [ ("field", string "playerSlug") ])
          "That player is not eligible for the expansion draft."
  in
  let from_team = League.string "team" choice in
  let player = League.integer "id" choice in
  let* to_id = League.team_id db team in
  let* from_id = League.team_id db from_team in
  let* caps = League.caps db season in
  League.room season (List.assoc to_id caps) ~abbr:team
    ~salary:(League.integer "salaryCost" choice);
  let number = picked + 1 in
  let* original =
    let+ spot = League.roster_spot db player in
    Option.get spot
  in
  let* () =
    exec db
      ("INSERT INTO \
        ExpansionPick(seasonId,pickNumber,fromTeamId,toTeamId,playerId,pickedAt) \
        VALUES(?,?,?,?,?," ^ now ^ ")")
      [ int season.id; int number; int from_id; int to_id; int player ]
  in
  let* pick_id = id db in
  let* () = League.move_roster db ~team:to_id ~player in
  let* () = ensure_feasible db season in
  let* () =
    if number = total_picks then
      exec db
        ("UPDATE ExpansionDraft SET completedAt=" ^ now ^ " WHERE seasonId=?")
        [ int season.id ]
    else Lwt.return_unit
  in
  let* spot = League.roster_spot db player in
  let+ after = read db season in
  let chosen =
    List.find
      (fun row -> League.integer "id" row = pick_id)
      (Json.get "picks" after |> Json.as_list)
  in
  Office.change ~kind:Expansion_selection ~public:true ~teams:[ from_id; to_id ]
    ~player ~expansion:pick_id
    ~summary:
      (team ^ " selected "
      ^ League.string "name" choice
      ^ " from " ^ from_team ^ ".")
    ~before:(Json.extend original [ ("pick", Json.null) ])
    ~after:(Json.extend (Option.get spot) [ ("pick", chosen) ])
    after

let undo db season _req body =
  let body = Input.object_ ~allow_actor:true [ "expectedPickId" ] "body" body in
  let expected = Input.require "expectedPickId" Input.positive_int_field body in
  League.demand_phase season [ Expansion_draft ];
  let* rows = picks db season ~latest:true in
  let chosen =
    match rows with
    | [] -> Error.conflict "No expansion pick can be undone."
    | _ -> exactly_one "Read the latest expansion pick" rows
  in
  let pick_id = League.integer "id" chosen in
  if pick_id <> expected then
    Error.conflict "The latest expansion pick changed. Refresh the board.";
  let* from_id = League.team_id db (League.string "fromTeam" chosen) in
  let* to_id = League.team_id db (League.string "toTeam" chosen) in
  let* player = League.player_id db (League.string "playerSlug" chosen) in
  let* audit =
    one ~json:[ "before" ] db [ "id"; "before" ]
      "SELECT id,\"before\" FROM LeagueTransaction WHERE expansionPickId=? AND \
       isPublic=1 ORDER BY id DESC LIMIT 1"
      [ int pick_id ]
  in
  let before = Json.get "before" audit in
  let* spot = League.roster_spot db player in
  let* () =
    League.restore_roster db season ~player ~from_team:to_id ~to_team:from_id
      before
  in
  let* () = exec db "DELETE FROM ExpansionPick WHERE id=?" [ int pick_id ] in
  let* () =
    exec db "UPDATE ExpansionDraft SET completedAt=NULL WHERE seasonId=?"
      [ int season.id ]
  in
  let* () = ensure_feasible db season in
  let* restored = League.roster_spot db player in
  let+ result = read db season in
  Office.change ~kind:Expansion_selection ~public:true ~player
    ~teams:[ from_id; to_id ]
    ~reverts:(League.integer "id" audit)
    ~summary:"Undid the last expansion pick."
    ~before:(Json.extend (Option.get spot) [ ("pick", chosen) ])
    ~after:(Json.extend (Option.get restored) [ ("pick", Json.null) ])
    result
