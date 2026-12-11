open Db
open Engine.Phase

let header db season =
  one db
    [ "firstTeam"; "protectionsLockedAt"; "completedAt" ]
    ("SELECT t.abbreviation AS firstTeam,"
    ^ timestamp "d.protectionsLockedAt"
    ^ " AS protectionsLockedAt," ^ timestamp "d.completedAt"
    ^ " AS completedAt FROM ExpansionDraft d"
    ^ " LEFT JOIN Team t ON t.id=d.firstTeamId WHERE d.seasonId=?")
    [ int season.League.id ]

let picks db season where params =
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
      e.seasonId=? AND " ^ where)
    (int season.League.id :: params)

let team_on_clock first picked =
  if picked = 24 then None
  else
    Option.map
      (fun first ->
        if picked mod 2 = 0 then first
        else if first = "SEA" then "LVJ"
        else "SEA")
      first

let read db season =
  let* header = header db season in
  let* picks = picks db season "1 ORDER BY e.pickNumber" [] in
  let* protections =
    rows ~json:[ "playerSlugs" ] db [ "team"; "playerSlugs" ]
      {sql|
        SELECT t.abbreviation AS team,(SELECT json_group_array(slug) FROM (
          SELECT p.slug FROM ExpansionProtection e JOIN Player p ON p.id=e.playerId
          WHERE e.seasonId=? AND e.teamId=t.id ORDER BY e.slot)) AS playerSlugs
        FROM Team t WHERE t.isExpansion=0 ORDER BY t.abbreviation
      |sql}
      [ int season.id ]
  in
  let+ available =
    if Json.get "completedAt" header <> Json.null then Lwt.return []
    else
      Catalog.player_rows db []
        {sql|
          WHERE t.isExpansion=0 AND c.playerId IS NOT NULL
            AND c.startSeasonYear <= ? AND (c.endSeasonYear IS NULL OR c.endSeasonYear >= ?)
            AND NOT EXISTS (SELECT 1 FROM ExpansionProtection e WHERE e.seasonId=? AND e.playerId=p.id)
            AND NOT EXISTS (SELECT 1 FROM ExpansionPick e WHERE e.seasonId=? AND e.fromTeamId=t.id)
          ORDER BY t.abbreviation,p.name,p.id
        |sql}
        [ int season.year; int season.year; int season.id; int season.id ]
  in
  let first =
    match Json.get "firstTeam" header with `String t -> Some t | _ -> None
  in
  let on_clock = team_on_clock first (List.length picks) in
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
  let body = Input.object_ ~allow_actor:true [ "playerSlugs" ] "body" body in
  let* header = header_for_write db season in
  if Json.get "protectionsLockedAt" header <> Json.null then
    Error.conflict "Expansion protections are locked.";
  let team = Input.param_team req in
  let slugs =
    Input.require "playerSlugs" (Input.an_array ~max:8 Input.slug_field) body
    |> Input.unique "playerSlugs"
  in
  if List.length slugs <> 8 then Error.invalid "Protect exactly eight players.";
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
  let* before = read db season in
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
  Office.change ~kind:"EXPANSION_SELECTION" ~teams:[ team_id ]
    ~summary:("Updated " ^ team ^ " expansion protections.")
    ~before:(Json.get "protections" before)
    ~after:(Json.get "protections" after)
    after

let lock db season _req body =
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* current = header_for_write db season in
  if Json.get "protectionsLockedAt" current <> Json.null then
    Error.conflict "Expansion protections are already locked.";
  let* incomplete =
    query db
      {sql|
        SELECT json_quote(t.abbreviation) FROM Team t WHERE t.isExpansion=0 AND
          (8 <> (SELECT COUNT(*) FROM ExpansionProtection e
                 JOIN RosterSpot r ON r.playerId=e.playerId AND r.teamId=e.teamId
                 WHERE e.seasonId=? AND e.teamId=t.id)
           OR NOT EXISTS (
                 SELECT 1 FROM RosterSpot r JOIN PlayerContract c ON c.playerId=r.playerId
                 WHERE r.teamId=t.id AND c.startSeasonYear <= ? AND (c.endSeasonYear IS NULL OR c.endSeasonYear >= ?)
                   AND NOT EXISTS (SELECT 1 FROM ExpansionProtection e WHERE e.seasonId=? AND e.playerId=r.playerId)))
        ORDER BY t.abbreviation
      |sql}
      [ int season.id; int season.year; int season.year; int season.id ]
  in
  if incomplete <> [] then
    Error.conflict
      ~details:(Json.obj [ ("teams", Json.list incomplete) ])
      "Every existing team must protect eight current players and leave one \
       eligible player unprotected.";
  let* () =
    exec db
      ("UPDATE ExpansionDraft SET protectionsLockedAt=" ^ now
     ^ " WHERE seasonId=?")
      [ int season.id ]
  in
  let+ after = read db season in
  Office.change ~kind:"EXPANSION_SELECTION"
    ~summary:"Locked expansion protections." ~before:current
    ~after:(Json.get "protectionsLockedAt" after)
    after

let toss db season _req body =
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* current = header_for_write db season in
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
  Office.change ~kind:"EXPANSION_SELECTION" ~teams:[ team ]
    ~summary:(winner ^ " won the expansion coin toss.")
    ~before:current
    ~after:(Json.get "firstTeam" after)
    after

let select db season _req body =
  let body =
    Input.object_ ~allow_actor:true [ "team"; "playerSlug" ] "body" body
  in
  let team = Input.require "team" Input.team_field body in
  let slug = Input.require "playerSlug" Input.slug_field body in
  let* _ = header_for_write db season in
  let* before = read db season in
  if Json.get "protectionsLockedAt" before = Json.null then
    Error.conflict "Lock expansion protections first.";
  if Json.get "onTheClock" before <> Json.string team then
    Error.conflict
      ~details:Json.(obj [ ("field", string "team") ])
      "That expansion team is not on the clock.";
  let* choice =
    match
      List.find_opt
        (fun player -> League.string "slug" player = slug)
        (Json.get "available" before |> Json.as_list)
    with
    | None ->
        Error.conflict
          ~details:Json.(obj [ ("field", string "playerSlug") ])
          "That player is not eligible for the expansion draft."
    | Some card -> Lwt.return card
  in
  let from_team = League.string "team" choice in
  let player = League.integer "id" choice in
  let* to_id = League.team_id db team in
  let* from_id = League.team_id db from_team in
  let* caps = League.caps db season in
  League.room season (List.assoc to_id caps) ~abbr:team
    ~salary:(League.integer "salaryCost" choice);
  let number = List.length (Json.get "picks" before |> Json.as_list) + 1 in
  let* original =
    one ~booleans:[ "isStarter" ] db
      [ "rotationOrder"; "targetMinutes"; "isStarter" ]
      "SELECT * FROM RosterSpot WHERE playerId=?"
      [ int player ]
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
  let* () =
    if number = 24 then
      exec db
        ("UPDATE ExpansionDraft SET completedAt=" ^ now ^ " WHERE seasonId=?")
        [ int season.id ]
    else Lwt.return_unit
  in
  let+ after = read db season in
  let chosen =
    List.find
      (fun row -> League.integer "id" row = pick_id)
      (Json.get "picks" after |> Json.as_list)
  in
  Office.change ~kind:"EXPANSION_SELECTION" ~public:true
    ~teams:[ from_id; to_id ] ~player ~expansion:pick_id
    ~summary:
      (team ^ " selected "
      ^ League.string "name" choice
      ^ " from " ^ from_team ^ ".")
    ~before:original ~after:chosen after

let undo db season _req body =
  let _ = Input.object_ ~allow_actor:true [] "body" body in
  let* _ = header_for_write db season in
  let* rows = picks db season "1 ORDER BY e.pickNumber DESC LIMIT 1" [] in
  let chosen =
    match rows with
    | [] -> Error.conflict "No expansion pick can be undone."
    | _ -> single rows
  in
  let pick_id = League.integer "id" chosen in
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
  let nullable key =
    match Json.get key before with `Int v -> int v | _ -> Null
  in
  let* () =
    exec db
      "UPDATE RosterSpot SET \
       teamId=?,rotationOrder=?,targetMinutes=?,isStarter=? WHERE playerId=? \
       AND teamId=?"
      [
        int from_id;
        nullable "rotationOrder";
        nullable "targetMinutes";
        bool (Json.get "isStarter" before = Json.bool true);
        int player;
        int to_id;
      ]
  in
  let* () = exec db "DELETE FROM ExpansionPick WHERE id=?" [ int pick_id ] in
  let* () =
    exec db "UPDATE ExpansionDraft SET completedAt=NULL WHERE seasonId=?"
      [ int season.id ]
  in
  let+ result = read db season in
  Office.change ~kind:"EXPANSION_SELECTION" ~public:true ~player
    ~teams:[ from_id; to_id ]
    ~reverts:(League.integer "id" audit)
    ~summary:"Undid the last expansion pick." ~before:chosen result
