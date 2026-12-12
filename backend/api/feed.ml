open Db

let common_fields =
  [
    "id";
    "kind";
    "seasonYear";
    "simDay";
    "summary";
    "teams";
    "playerSlug";
    "createdAt";
  ]

let audit_fields =
  [
    "actorNote"; "before"; "after"; "hasSnapshot"; "revertsId"; "rolledBackById";
  ]

let entries ?(admin = false) ?(extras = []) ?(join = "") db where args =
  let extra_fields =
    if admin then
      ", x.actorNote, x.\"before\", x.\"after\", x.snapshotFile IS NOT NULL AS \
       hasSnapshot, x.revertsId, x.rolledBackById"
    else ""
  in
  rows
    ~json:(if admin then [ "teams"; "before"; "after" ] else [ "teams" ])
    ~booleans:(if admin then [ "hasSnapshot" ] else [])
    db
    (common_fields @ (if admin then audit_fields else []) @ List.map fst extras)
    ("SELECT x.id, x.kind, s.startYear AS seasonYear, x.simDay, x.notes AS \
      summary, " ^ timestamp "x.createdAt"
   ^ " AS createdAt, p.slug AS playerSlug, "
   ^ {sql|(SELECT json_group_array(abbreviation) FROM (
           SELECT t.abbreviation FROM LeagueTransactionTeam tt JOIN Team t ON t.id = tt.teamId
           WHERE tt.transactionId = x.id ORDER BY t.abbreviation)) AS teams|sql}
   ^ extra_fields
    ^ String.concat ""
        (List.map
           (fun (name, expression) -> ", " ^ expression ^ " AS " ^ name)
           extras)
    ^ {sql| FROM LeagueTransaction x JOIN SimSeason s ON x.seasonId = s.id
          LEFT JOIN Player p ON x.playerId = p.id |sql}
    ^ join ^ " WHERE "
    ^ (if admin then ""
       else
         "x.isPublic=1 AND " ^ Audit_sql.unreversed "x" ^ " AND (NOT "
         ^ Audit_sql.generated_injury "x"
         ^ {sql| OR EXISTS (
           SELECT 1 FROM LeagueTransaction source
           WHERE source.id=json_extract(x."after",'$.sourceAuditId') AND |sql}
         ^ Audit_sql.active "source" ^ ")) AND ")
    ^ where)
    args

let filters db req =
  let* team =
    match Input.query_team req with
    | None -> Lwt.return_none
    | Some abbr -> Lwt.map Option.some (League.team_id db abbr)
  in
  let kind = Input.query req "kind" (Input.choice "kind" League.kinds) in
  let limit, offset = Input.page req in
  Lwt.return (team, kind, limit, offset)

let filter_sql =
  {sql|
    (? IS NULL OR x.kind = ?) AND (? IS NULL OR EXISTS(
    SELECT 1 FROM LeagueTransactionTeam tf WHERE tf.transactionId = x.id AND tf.teamId = ?))
    ORDER BY x.id DESC LIMIT ? OFFSET ?
  |sql}

let filter_args team kind limit offset =
  [
    option text kind;
    option text kind;
    option int team;
    option int team;
    int (limit + 1);
    int offset;
  ]

let public_entries db season team kind limit offset =
  entries db
    ("x.seasonId = ? AND " ^ filter_sql)
    (int season.League.id :: filter_args team kind limit offset)

let public db req =
  let* season = League.find_season db (Input.year req) in
  let* team, kind, limit, offset = filters db req in
  let+ items = public_entries db season team kind limit offset in
  League.page
    [ ("seasonYear", Json.int season.year) ]
    "transactions" limit offset items

let audit_visibility = function
  | Some "INJURY_EDIT" -> "1"
  | _ -> "NOT " ^ Audit_sql.generated_injury "x"

let latest_change db =
  scalar_int db
    ("SELECT COALESCE(MAX(id),0) AS value FROM LeagueTransaction x WHERE "
   ^ Audit_sql.reversible "x")
    []

let audit_entries ~recoverable db where args =
  let+ items =
    entries ~admin:true
      ~extras:[ ("snapshotFile", "x.snapshotFile") ]
      db where args
  in
  List.map
    (fun item ->
      let available = recoverable (Json.get "snapshotFile" item) in
      Json.obj
        (("recoverable", Json.bool available)
        :: List.remove_assoc "snapshotFile" (Json.fields item)))
    items

let audit ~recoverable db req =
  let* team, kind, limit, offset = filters db req in
  let* latest = latest_change db in
  let+ items =
    audit_entries ~recoverable db
      (audit_visibility kind ^ " AND " ^ filter_sql)
      (filter_args team kind limit offset)
  in
  League.page [ ("latestId", Json.int latest) ] "entries" limit offset items

let popularity_fields =
  [ "id"; "seasonYear"; "previousValue"; "newValue"; "reason"; "createdAt" ]

let popularity_log db where args =
  rows db popularity_fields
    ("SELECT p.id, s.startYear AS seasonYear, p.previousValue, p.newValue, \
      p.reason, " ^ timestamp "p.createdAt"
   ^ " AS createdAt FROM PopularityLog p JOIN SimSeason s ON p.seasonId = s.id \
      WHERE " ^ where)
    args

let popularity db req =
  let* current = League.current db in
  let* season =
    match Input.year req with
    | Some y when y <> current.year -> League.find_season db (Some y)
    | _ -> Lwt.return current
  in
  if season.year > current.year then
    Error.not_found "Popularity history is unavailable until this season opens.";
  let limit, offset = Input.page req in
  let* value =
    scalar_int db
      {sql|
        SELECT CASE
          WHEN selected.id=current.id THEN settings.popularity
          WHEN selected.startYear<current.startYear THEN COALESCE(
            (SELECT p.newValue FROM PopularityLog p JOIN SimSeason s ON s.id=p.seasonId
              WHERE s.startYear<=selected.startYear ORDER BY s.startYear DESC,p.id DESC LIMIT 1),
            (SELECT p.previousValue FROM PopularityLog p JOIN SimSeason s ON s.id=p.seasonId
              WHERE s.startYear>selected.startYear ORDER BY s.startYear,p.id LIMIT 1),
            settings.popularity)
          END AS value
        FROM LeagueSettings settings JOIN SimSeason current ON current.id=settings.currentSeasonId
        JOIN SimSeason selected ON selected.id=? WHERE settings.id=1
      |sql}
      [ int season.id ]
  in
  let+ history =
    popularity_log db "p.seasonId=? ORDER BY p.id DESC LIMIT ? OFFSET ?"
      [ int season.id; int (limit + 1); int offset ]
  in
  let visible, next = League.page_slice limit offset history in
  Json.obj
    [
      ("value", Json.int value);
      ("history", Json.list (List.rev visible));
      ("nextOffset", Json.option Json.int next);
    ]

let team_page standings db req =
  let abbr = Input.param_team req in
  let* season = League.current db in
  let* team = League.team db abbr in
  let id = League.integer "id" team in
  let* table = standings db req in
  let standing =
    Json.get "conferences" table
    |> Json.as_list
    |> List.concat_map (fun group -> Json.get "teams" group |> Json.as_list)
    |> List.find (fun row -> League.string "team" row = abbr)
  in
  let* caps = League.caps ~team:id db season in
  let* roster = Catalog.roster db id in
  let* picks =
    Catalog.picks db "d.ownerTeamId = ? AND d.draftYear >= ?"
      [ int id; int season.year ]
  in
  let* unassigned =
    Catalog.picks db
      "d.originalTeamId = ? AND d.ownerTeamId IS NULL AND d.draftYear >= ? AND \
       d.status='UNRESOLVED'"
      [ int id; int season.year ]
  in
  let* tactics = Catalog.tactics db id in
  let* staff = Catalog.staff db id in
  let* games =
    Games.list db
      "g.seasonId = ? AND g.revealedAt IS NOT NULL AND (g.homeTeamId = ? OR \
       g.awayTeamId = ?) ORDER BY day DESC, g.id DESC LIMIT 5"
      [ int season.id; int id; int id ]
  in
  let+ transactions = public_entries db season (Some id) None 10 0 in
  let transactions = List.take 10 transactions in
  Json.(
    obj
      [
        ("team", team);
        ("standing", standing);
        ("cap", League.cap_json season (List.assoc id caps));
        ("roster", list roster);
        ("picks", list picks);
        ("unassignedPicks", list unassigned);
        ("tactics", option Fun.id tactics);
        ("staff", list staff);
        ("recentGames", list games);
        ("transactions", list transactions);
      ])
