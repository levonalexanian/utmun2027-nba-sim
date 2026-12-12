open Db

type t = {
  db_path : string;
  snapshot_dir : string;
  migrations_dir : string;
  invalidate : unit -> unit;
  lock : Lwt_mutex.t;
  checkpoint_lock : Lwt_mutex.t;
  mutable simulating : bool;
  snapshot_limit : int;
}

let create ~db_path ~migrations_dir ~invalidate =
  let snapshot_dir =
    Sys.getenv_opt "SNAPSHOT_DIR"
    |> Option.value
         ~default:(Filename.concat (Filename.dirname db_path) ".nba-snapshots")
  in
  let snapshot_limit =
    match Sys.getenv_opt "SNAPSHOT_LIMIT" with
    | None -> 16
    | Some value -> (
        match int_of_string_opt value with
        | Some n when n >= 1 -> n
        | _ -> failwith "SNAPSHOT_LIMIT must be a positive integer.")
  in
  {
    db_path;
    snapshot_dir;
    migrations_dir;
    invalidate;
    lock = Lwt_mutex.create ();
    checkpoint_lock = Lwt_mutex.create ();
    simulating = false;
    snapshot_limit;
  }

let check_idle office =
  if office.simulating then
    Error.conflict ~code:"SIMULATION_BUSY" "A simulation is in progress."

let write_lock office f =
  check_idle office;
  Lwt_mutex.with_lock office.lock f

let start_simulation office =
  check_idle office;
  office.simulating <- true;
  Lwt.catch
    (fun () -> Lwt_mutex.lock office.lock)
    (fun error ->
      office.simulating <- false;
      Lwt.fail error)

let stop_simulation office =
  office.simulating <- false;
  Lwt_mutex.unlock office.lock

let checkpoint_key () =
  Engine.Checkpoint_key.generate () |> Engine.Checkpoint_key.to_string

let valid_key key = Option.is_some (Engine.Checkpoint_key.of_string key)

let checkpoint_path office key =
  if not (valid_key key) then
    Error.conflict "This recovery point uses an unsupported snapshot path.";
  Filename.concat office.snapshot_dir key

let snapshot_exists path =
  match (Unix.lstat path).st_kind with
  | Unix.S_REG -> true
  | _ -> false
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> false

let mkdir dir =
  try Unix.mkdir dir 0o700
  with Unix.Unix_error (Unix.EEXIST, _, _) when Sys.is_directory dir -> ()

let remove_private_file path =
  try Unix.unlink path with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> ()
  | error ->
      Dream.warning (fun log ->
          log "Private database cleanup: %s" (Printexc.to_string error))

let remove_snapshot office key =
  if valid_key key then remove_private_file (checkpoint_path office key)

let vacuum source dest =
  let db = Sqlite3.db_open ~mode:`READONLY source in
  Fun.protect
    ~finally:(fun () -> ignore (Sqlite3.db_close db))
    (fun () ->
      Sqlite3.busy_timeout db 5000;
      let stmt = Sqlite3.prepare db "VACUUM INTO ?" in
      Fun.protect
        ~finally:(fun () -> ignore (Sqlite3.finalize stmt))
        (fun () ->
          Sqlite3.Rc.check (Sqlite3.bind_text stmt 1 dest);
          Sqlite3.Rc.check (Sqlite3.step stmt)))

let create_private_copy ~next_path work =
  let rec reserve remaining =
    let path = next_path () in
    match
      Unix.openfile path [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ] 0o600
    with
    | fd -> (path, fd)
    | exception Unix.Unix_error (Unix.EEXIST, _, _) when remaining > 0 ->
        reserve (remaining - 1)
  in
  let path, fd = reserve 7 in
  try
    Unix.close fd;
    work path
  with error ->
    let trace = Printexc.get_raw_backtrace () in
    remove_private_file path;
    Printexc.raise_with_backtrace error trace

let make_snapshot ?(next_key = checkpoint_key) office =
  Lwt_preemptive.detach
    (fun () ->
      mkdir office.snapshot_dir;
      create_private_copy
        ~next_path:(fun () -> checkpoint_path office (next_key ()))
        (fun path ->
          vacuum office.db_path path;
          let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
          Fun.protect
            ~finally:(fun () -> Unix.close fd)
            (fun () -> Unix.fsync fd);
          let fd = Unix.openfile office.snapshot_dir [ Unix.O_RDONLY ] 0 in
          Fun.protect
            ~finally:(fun () -> Unix.close fd)
            (fun () -> Unix.fsync fd);
          Filename.basename path))
    ()

type change = {
  kind : Engine.Audit_kind.t;
  summary : string;
  before : Json.t option;
  after : Json.t option;
  public : bool;
  teams : int list;
  player : int option;
  trade : int option;
  pick : int option;
  bid : int option;
  expansion : int option;
  reverts : int option;
  supersedes : int list;
  revealed_games : int list;
  result : Json.t;
}

let change ?before ?after ?(public = false) ?(teams = []) ?player ?trade ?pick
    ?bid ?expansion ?reverts ?(supersedes = []) ?(revealed_games = []) ~kind
    ~summary result =
  {
    kind;
    summary;
    before;
    after;
    public;
    teams;
    player;
    trade;
    pick;
    bid;
    expansion;
    reverts;
    supersedes;
    revealed_games;
    result;
  }

let audit db season ~actor ~snapshot change =
  let* audit_id =
    Engine_backend.unwrap
      (Engine.Db.write_audit db
         {
           season_id = season.League.id;
           kind = change.kind;
           summary = change.summary;
           before = change.before;
           after = change.after;
           sim_day = season.public_day;
           public = change.public;
           actor;
           snapshot;
           player = change.player;
           trade = change.trade;
           pick = change.pick;
           bid = change.bid;
           expansion = change.expansion;
           reverts = change.reverts;
           teams = change.teams;
         })
  in
  let+ () =
    Lwt_list.iter_s
      (fun id ->
        exec db "UPDATE LeagueTransaction SET rolledBackById=? WHERE id=?"
          [ int audit_id; int id ])
      change.supersedes
  in
  audit_id

let publish_injuries db season ~source games =
  let* injuries =
    rows db
      [
        "id";
        "playerId";
        "teamId";
        "name";
        "gameId";
        "gamesOut";
        "description";
        "simDay";
      ]
      ("SELECT \
        i.id,i.playerId,b.teamId,p.name,i.gameId,i.gamesOut,i.description,"
     ^ Games.game_day ^ " AS simDay"
     ^ {sql|
        FROM Injury i JOIN Game g ON g.id=i.gameId
        JOIN BoxScoreLine b ON b.gameId=i.gameId AND b.playerId=i.playerId
        JOIN Player p ON p.id=i.playerId
        WHERE g.revealedAt IS NOT NULL AND i.seasonId=? AND i.gameId IN (SELECT value FROM json_each(?))
        ORDER BY simDay,i.id|sql}
      )
      [ int season.League.id; text (Json.to_string (Json.ints games)) ]
  in
  Lwt_list.iter_s
    (fun row ->
      let key name = League.integer name row in
      let games = key "gamesOut" in
      let summary =
        Printf.sprintf "%s: %s (%d %s)." (League.string "name" row)
          (League.string "description" row)
          games
          (if games = 1 then "game" else "games")
      in
      let after =
        Json.(
          obj
            [
              ("sourceAuditId", int source);
              ("gameId", int (key "gameId"));
              ("injuryId", int (key "id"));
              ("gamesOut", int games);
            ])
      in
      let season = { season with public_day = key "simDay" } in
      let notice =
        change ~kind:Injury_edit ~public:true ~summary ~after
          ~player:(key "playerId")
          ~teams:[ key "teamId" ]
          Json.null
      in
      Lwt.map ignore (audit db season ~actor:None ~snapshot:None notice))
    injuries

let write_result ?(undoable = true) id data =
  Json.obj
    [
      ("data", data); ("auditId", Json.int id); ("undoable", Json.bool undoable);
    ]

let get_audit db id =
  let+ values = Feed.entries ~admin:true db "x.id = ?" [ int id ] in
  exactly_one "Read saved audit entry" values

let prune office req =
  Lwt.catch
    (fun () ->
      Lwt_mutex.with_lock office.checkpoint_lock (fun () ->
          let* expired, referenced =
            Db.use req (fun db ->
                transaction ~write:true db (fun db ->
                    let* expired =
                      rows db [ "id"; "snapshotFile" ]
                        ({sql|
                  WITH checkpoints AS (
                    SELECT id FROM LeagueTransaction
                    WHERE snapshotFile IS NOT NULL
                      AND kind IN (|sql}
                       ^ Audit_sql.retained_checkpoint_kinds
                       ^ {sql|)
                    ORDER BY id DESC LIMIT ?
                  ), latest AS (
                    SELECT MAX(id) AS id FROM LeagueTransaction x WHERE |sql}
                       ^ Audit_sql.reversible "x"
                       ^ {sql|
                  )
                  SELECT id,snapshotFile FROM LeagueTransaction
                  WHERE snapshotFile IS NOT NULL
                    AND id NOT IN (SELECT id FROM checkpoints)
                    AND id IS NOT (SELECT id FROM latest)
                |sql}
                        )
                        [ int office.snapshot_limit ]
                    in
                    let* () =
                      Lwt_list.iter_s
                        (fun row ->
                          exec db
                            "UPDATE LeagueTransaction SET snapshotFile=NULL \
                             WHERE id=?"
                            [ int (League.integer "id" row) ])
                        expired
                    in
                    let+ referenced =
                      query db
                        "SELECT json_quote(snapshotFile) FROM \
                         LeagueTransaction WHERE snapshotFile IS NOT NULL"
                        []
                    in
                    (expired, List.map Json.as_string referenced)))
          in
          List.iter
            (fun row ->
              remove_snapshot office (League.string "snapshotFile" row))
            expired;
          let live = Hashtbl.create (List.length referenced) in
          List.iter (fun key -> Hashtbl.replace live key ()) referenced;
          (if Sys.file_exists office.snapshot_dir then
             let cutoff = Unix.gettimeofday () -. 3600. in
             Sys.readdir office.snapshot_dir
             |> Array.iter (fun key ->
                 if valid_key key && not (Hashtbl.mem live key) then
                   let path = checkpoint_path office key in
                   match Unix.lstat path with
                   | stat
                     when stat.st_kind = Unix.S_REG && stat.st_mtime < cutoff ->
                       remove_snapshot office key
                   | _ -> ()
                   | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()));
          Lwt.return_unit))
    (fun error ->
      Dream.warning (fun log ->
          log "Snapshot retention: %s" (Printexc.to_string error));
      Lwt.return_unit)

let without_lost_snapshot office work =
  let* key = make_snapshot office in
  Lwt.catch
    (fun () -> work key)
    (fun error ->
      remove_snapshot office key;
      Lwt.fail error)

let change_request ?(status = `OK) office handler req body =
  let actor = Input.actor body in
  write_lock office (fun () ->
      Lwt.no_cancel
        (let snapshot = ref None in
         let* audit_id, change =
           Lwt.catch
             (fun () ->
               Db.use req (fun db ->
                   transaction ~write:true db (fun db ->
                       let* season = League.current db in
                       let* change = handler db season req body in
                       (* The snapshot reader sees the committed state while this write is uncommitted. *)
                       let* key = make_snapshot office in
                       snapshot := Some key;
                       let* season =
                         match change.kind with
                         | Phase_change | Postseason_reveal -> League.current db
                         | _ -> Lwt.return season
                       in
                       let* audit_id =
                         audit db season ~actor ~snapshot:!snapshot change
                       in
                       let+ () =
                         match change.revealed_games with
                         | [] -> Lwt.return_unit
                         | games ->
                             publish_injuries db season ~source:audit_id games
                       in
                       (audit_id, change))))
             (fun error ->
               Option.iter (remove_snapshot office) !snapshot;
               Lwt.fail error)
         in
         (match change.kind with
         | Free_agent_bid | Trade_pending | Trade_rejected -> ()
         | _ -> office.invalidate ());
         let* () = prune office req in
         Http.json ~status (write_result audit_id change.result)))

let overview db =
  let* season = League.current db in
  let* pending_trades =
    scalar_int db
      "SELECT COUNT(*) AS value FROM Trade WHERE seasonId = ? AND status = \
       'PENDING'"
      [ int season.id ]
  in
  let* pending_bids = Bids.count db (Bids.Season season.id) in
  let* last_run =
    Feed.entries ~admin:true db
      "x.kind = 'SIM_RUN' AND x.seasonId = ? AND x.rolledBackById IS NULL \
       ORDER BY x.id DESC LIMIT 1"
      [ int season.id ]
  in
  let+ audit =
    Feed.entries ~admin:true db
      (Feed.audit_visibility None ^ " ORDER BY x.id DESC LIMIT 10")
      []
  in
  Json.(
    obj
      [
        ("status", League.status season);
        ("pendingTrades", int pending_trades);
        ("pendingBids", int pending_bids);
        ( "lastSimulation",
          match last_run with entry :: _ -> entry | [] -> null );
        ("audit", list audit);
      ])

let recovery_path office = function
  | `String key when valid_key key ->
      let path = checkpoint_path office key in
      if snapshot_exists path then Some path else None
  | _ -> None

let snapshot_extras = [ ("snapshotFile", "x.snapshotFile") ]
let omit key item = Json.obj (List.remove_assoc key (Json.fields item))

let get_recovery_point office db id =
  let+ entries =
    Feed.entries ~admin:true ~extras:snapshot_extras db "x.id=?" [ int id ]
  in
  let entry = resource "That recovery point is unavailable." entries in
  if not (League.boolean "hasSnapshot" entry) then
    Error.not_found "That recovery point is unavailable.";
  let path = recovery_path office (Json.get "snapshotFile" entry) in
  (omit "snapshotFile" entry, path)

let state_tables =
  [
    "LeagueSettings";
    "SeasonTeam";
    "TeamTactics";
    "TeamStaff";
    "PopularityLog";
    "RosterSpot";
    "PlayerContract";
    "PlayoffSeries";
    "Game";
    "BoxScoreLine";
    "Injury";
    "DraftPick";
    "FreeAgent";
    "FreeAgentAllowedTeam";
    "FreeAgentBid";
    "Trade";
    "TradeParticipant";
    "TradeAsset";
    "ExpansionDraft";
    "ExpansionProtection";
    "ExpansionPick";
  ]

let invalid_checkpoint message =
  Dream.warning (fun log -> log "Invalid checkpoint: %s" message);
  Error.conflict ~code:"SNAPSHOT_INVALID"
    "This checkpoint failed database validation and cannot be restored."

let checkpoint_columns db schema table =
  query db
    {sql|SELECT json_array(name,type,"notnull",dflt_value,pk,hidden)
      FROM pragma_table_xinfo(?,?) ORDER BY cid|sql}
    [ text table; text schema ]

let validate_checkpoint_schema db =
  Lwt_list.iter_s
    (fun table ->
      let* live = checkpoint_columns db "main" table in
      let+ saved = checkpoint_columns db "checkpoint" table in
      if live = [] || live <> saved then
        invalid_checkpoint ("Column mismatch in " ^ table))
    ("SimSeason" :: "LeagueTransaction" :: state_tables)

let with_checkpoint office db path work =
  let inspect db_path =
    Migrate.inspect_checkpoint ~db_path ~migrations_dir:office.migrations_dir
  in
  let* upgraded =
    Lwt.catch
      (fun () ->
        Lwt.no_cancel
          (Lwt_preemptive.detach
             (fun () ->
               if not (inspect path) then None
               else
                 create_private_copy
                   ~next_path:(fun () ->
                     checkpoint_path office (checkpoint_key ()))
                   (fun copy ->
                     let upgrade () =
                       vacuum path copy;
                       ignore
                         (Migrate.run ~db_path:copy
                            ~migrations_dir:office.migrations_dir);
                       ignore (inspect copy);
                       Some copy
                     in
                     Fun.protect
                       ~finally:(fun () ->
                         List.iter
                           (fun suffix -> remove_private_file (copy ^ suffix))
                           [ "-wal"; "-shm"; "-journal" ])
                       upgrade))
             ()))
      (function
        | Migrate.Error message -> invalid_checkpoint message
        | error -> Lwt.fail error)
  in
  Lwt.finalize
    (fun () ->
      let source = Option.value ~default:path upgraded in
      let* () =
        Lwt.catch
          (fun () -> exec db "ATTACH DATABASE ? AS checkpoint" [ text source ])
          (fun error -> invalid_checkpoint (Printexc.to_string error))
      in
      Lwt.finalize
        (fun () ->
          let* () = validate_checkpoint_schema db in
          work ())
        (fun () ->
          Lwt.catch
            (fun () ->
              if usable () then exec db "DETACH DATABASE checkpoint" []
              else Lwt.return_unit)
            (discard db "SQLite checkpoint detach")))
    (fun () ->
      Option.iter remove_private_file upgraded;
      Lwt.return_unit)

let snapshots office db req =
  let limit, offset = Input.page req in
  let+ items =
    Feed.entries ~admin:true ~extras:snapshot_extras db
      "x.snapshotFile IS NOT NULL ORDER BY x.id DESC LIMIT ? OFFSET ?"
      [ int (limit + 1); int offset ]
  in
  let items =
    List.map
      (fun item ->
        let recoverable = recovery_path office (Json.get "snapshotFile" item) in
        Json.extend (omit "snapshotFile" item)
          [ ("recoverable", Json.bool (Option.is_some recoverable)) ])
      items
  in
  League.page [] "snapshots" limit offset items

let state_diff =
  {sql|(
    SELECT live.id,
      CASE WHEN saved.id IS NULL OR saved.rolledBackById IS NOT NULL THEN 'DISCARDED'
           ELSE 'REACTIVATED' END AS impact
    FROM main.LeagueTransaction live LEFT JOIN checkpoint.LeagueTransaction saved ON saved.id=live.id
    WHERE (live.rolledBackById IS NULL AND (saved.id IS NULL OR saved.rolledBackById IS NOT NULL))
       OR (live.rolledBackById IS NOT NULL AND saved.id IS NOT NULL AND saved.rolledBackById IS NULL)
  )|sql}

let snapshot_info office req =
  let id = Input.param_id req in
  let limit, offset = Input.page req in
  Lwt_mutex.with_lock office.checkpoint_lock (fun () ->
      Db.read req (fun db ->
          let* entry, path = get_recovery_point office db id in
          let+ entries =
            match path with
            | None -> Lwt.return []
            | Some path ->
                with_checkpoint office db path (fun () ->
                    transaction db (fun db ->
                        Feed.entries ~admin:true
                          ~extras:[ ("impact", "diff.impact") ]
                          ~join:("JOIN " ^ state_diff ^ " diff ON diff.id=x.id")
                          db "1 ORDER BY x.id DESC LIMIT ? OFFSET ?"
                          [ int (limit + 1); int offset ]))
          in
          let visible, next = League.page_slice limit offset entries in
          let entries kind =
            List.filter_map
              (fun entry ->
                if kind = League.string "impact" entry then
                  Some (omit "impact" entry)
                else None)
              visible
          in
          Json.obj
            [
              ( "snapshot",
                Json.extend entry
                  [ ("recoverable", Json.bool (Option.is_some path)) ] );
              ("affectedEntries", Json.list (entries "DISCARDED"));
              ("reactivatedEntries", Json.list (entries "REACTIVATED"));
              ("nextOffset", Json.option Json.int next);
            ]))

let manual_snapshot office req body =
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.require "reason" Input.note body in
  write_lock office (fun () ->
      Lwt.no_cancel
        (let* audit_id, entry =
           without_lost_snapshot office (fun key ->
               Db.use req (fun db ->
                   transaction ~write:true db (fun db ->
                       let* season = League.current db in
                       let change =
                         change ~kind:Snapshot_created ~summary:reason Json.null
                       in
                       let* season =
                         match change.kind with
                         | Phase_change | Postseason_reveal -> League.current db
                         | _ -> Lwt.return season
                       in
                       let* audit_id =
                         audit db season ~actor:(Input.actor body)
                           ~snapshot:(Some key) change
                       in
                       let+ entry = get_audit db audit_id in
                       (audit_id, entry))))
         in
         let* () = prune office req in
         Http.json ~status:`Created
           (write_result ~undoable:false audit_id entry)))

let restore_state db =
  let* () = exec db "PRAGMA defer_foreign_keys = ON" [] in
  let* () =
    exec db
      {sql|CREATE TEMP TABLE pre_restore_audit AS
          SELECT id, tradeId, draftPickId, freeAgentBidId, expansionPickId FROM LeagueTransaction|sql}
      []
  in
  let* () =
    Lwt_list.iter_s
      (fun table -> exec db ("DELETE FROM main." ^ table) [])
      (List.rev state_tables)
  in
  let copy table =
    let* names =
      query db
        {sql|SELECT json_quote(name) FROM pragma_table_xinfo(?, 'main')
          WHERE hidden=0 ORDER BY cid|sql}
        [ text table ]
    in
    let columns =
      List.map (fun name -> Printf.sprintf "\"%s\"" (Json.as_string name)) names
      |> String.concat ","
    in
    exec db
      ("INSERT INTO main." ^ table ^ "(" ^ columns ^ ") SELECT " ^ columns
     ^ " FROM checkpoint." ^ table)
      []
  in
  let* () = Lwt_list.iter_s copy state_tables in
  let* () =
    exec db
      {sql|UPDATE SimSeason SET (seed, lotterySeed, lotteryRevealedCount, phase, salaryCap,
        maxIndividualSalary, tradeDeadlinePassed, regularSeasonDay) =
        (SELECT seed, lotterySeed, lotteryRevealedCount, phase, salaryCap,
          maxIndividualSalary, tradeDeadlinePassed, regularSeasonDay FROM checkpoint.SimSeason saved
         WHERE saved.id = SimSeason.id)|sql}
      []
  in
  let* () =
    exec db
      {sql|
        UPDATE LeagueTransaction SET (tradeId, draftPickId, freeAgentBidId, expansionPickId) = (
          SELECT t.id, p.id, b.id, e.id FROM pre_restore_audit a
          LEFT JOIN checkpoint.LeagueTransaction saved ON saved.id=a.id
          LEFT JOIN Trade t ON t.id = CASE WHEN saved.id IS NOT NULL THEN saved.tradeId ELSE a.tradeId END
          LEFT JOIN DraftPick p ON p.id = CASE WHEN saved.id IS NOT NULL THEN saved.draftPickId ELSE a.draftPickId END
          LEFT JOIN FreeAgentBid b ON b.id = CASE WHEN saved.id IS NOT NULL THEN saved.freeAgentBidId ELSE a.freeAgentBidId END
          LEFT JOIN ExpansionPick e ON e.id = CASE WHEN saved.id IS NOT NULL THEN saved.expansionPickId ELSE a.expansionPickId END
          WHERE a.id = LeagueTransaction.id)
      |sql}
      []
  in
  exec db "DROP TABLE pre_restore_audit" []

let rollback office req body ~undo =
  let entry_id = Input.param_id req in
  let body =
    Input.object_ ~allow_actor:true
      (if undo then [] else [ "confirmation"; "reason" ])
      "body" body
  in
  if not undo then Input.confirmation "ROLLBACK" body;
  let reason =
    if undo then "Undo the latest change."
    else Input.require "reason" Input.note body
  in
  write_lock office (fun () ->
      Lwt.no_cancel
        (let* id, status =
           Db.use req (fun db ->
               let* _, recovery = get_recovery_point office db entry_id in
               let path =
                 match recovery with
                 | Some path -> path
                 | None -> Error.not_found "The snapshot file is unavailable."
               in
               let* () =
                 if undo then (
                   let+ latest =
                     scalar_int db
                       ("SELECT COALESCE(MAX(id),0) AS value FROM \
                         LeagueTransaction x WHERE " ^ Audit_sql.reversible "x"
                       )
                       []
                   in
                   if latest <> entry_id then
                     Error.conflict "Only the latest change can be undone.")
                 else Lwt.return_unit
               in
               without_lost_snapshot office (fun rescue_key ->
                   with_checkpoint office db path (fun () ->
                       let* result =
                         transaction ~write:true db (fun db ->
                             let* before = League.current db in
                             let* () = restore_state db in
                             let* restored = League.current db in
                             let status = League.status restored in
                             let change =
                               change ~kind:Rollback ~summary:reason
                                 ~before:(League.status before) ~after:status
                                 ~reverts:entry_id status
                             in
                             let* id =
                               audit db restored ~actor:(Input.actor body)
                                 ~snapshot:(Some rescue_key) change
                             in
                             let* () =
                               exec db
                                 ({sql|UPDATE LeagueTransaction SET rolledBackById = ?
                             WHERE id < ? AND rolledBackById IS NULL
                               AND id IN (SELECT id FROM |sql}
                                ^ state_diff
                                ^ {sql| WHERE impact='DISCARDED')
                               AND NOT EXISTS (SELECT 1 FROM checkpoint.LeagueTransaction saved
                                 WHERE saved.id = LeagueTransaction.id)|sql}
                                 )
                                 [ int id; int id ]
                             in
                             let+ () =
                               exec db
                                 {sql|UPDATE LeagueTransaction SET rolledBackById =
                             (SELECT saved.rolledBackById FROM checkpoint.LeagueTransaction saved WHERE saved.id = LeagueTransaction.id)
                             WHERE EXISTS (SELECT 1 FROM checkpoint.LeagueTransaction saved WHERE saved.id = LeagueTransaction.id)|sql}
                                 []
                             in
                             (id, status))
                       in
                       office.invalidate ();
                       Lwt.return result)))
         in
         let* () = prune office req in
         Http.json (write_result id status)))
