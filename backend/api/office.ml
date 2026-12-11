open Db

type t = {
  db_path : string;
  snapshot_dir : string;
  invalidate : unit -> unit;
  lock : Lwt_mutex.t;
  mutable simulating : bool;
  snapshot_limit : int;
}

let create ~db_path ~invalidate =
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
    invalidate;
    lock = Lwt_mutex.create ();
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
  let bytes =
    In_channel.with_open_bin "/dev/urandom" (fun input ->
        really_input_string input 16)
  in
  let hex = Buffer.create 32 in
  String.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex ^ ".db"

let valid_key key =
  String.length key = 35
  && String.ends_with ~suffix:".db" key
  && String.for_all
       (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false)
       (String.sub key 0 32)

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

let remove_snapshot office key =
  if valid_key key then
    try Sys.remove (checkpoint_path office key)
    with Sys_error message ->
      Dream.warning (fun log -> log "Snapshot cleanup: %s" message)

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

let make_snapshot office =
  Lwt_preemptive.detach
    (fun () ->
      mkdir office.snapshot_dir;
      let key = checkpoint_key () in
      let path = checkpoint_path office key in
      try
        let fd =
          Unix.openfile path [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ] 0o600
        in
        Unix.close fd;
        vacuum office.db_path path;
        let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
        Fun.protect ~finally:(fun () -> Unix.close fd) (fun () -> Unix.fsync fd);
        let fd = Unix.openfile office.snapshot_dir [ Unix.O_RDONLY ] 0 in
        Fun.protect ~finally:(fun () -> Unix.close fd) (fun () -> Unix.fsync fd);
        key
      with error ->
        remove_snapshot office key;
        raise error)
    ()

type change = {
  kind : string;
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
  result : Json.t;
}

let change ?before ?after ?(public = false) ?(teams = []) ?player ?trade ?pick
    ?bid ?expansion ?reverts ?(supersedes = []) ~kind ~summary result =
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
    result;
  }

let audit db season ~actor ~snapshot change =
  let* () =
    exec db
      ("INSERT INTO \
        LeagueTransaction(seasonId,kind,notes,\"before\",\"after\",simDay,isPublic,actorNote,"
     ^ "snapshotFile,playerId,tradeId,draftPickId,freeAgentBidId,expansionPickId,revertsId,createdAt)"
     ^ "VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?," ^ now ^ ")")
      [
        int season.League.id;
        text change.kind;
        text change.summary;
        option (fun v -> text (Json.to_string v)) change.before;
        option (fun v -> text (Json.to_string v)) change.after;
        int season.public_day;
        bool change.public;
        option text actor;
        option text snapshot;
        option int change.player;
        option int change.trade;
        option int change.pick;
        option int change.bid;
        option int change.expansion;
        option int change.reverts;
      ]
  in
  let* audit_id = id db in
  let* () =
    Lwt_list.iter_s
      (fun team ->
        exec db
          "INSERT INTO LeagueTransactionTeam(transactionId,teamId) VALUES (?,?)"
          [ int audit_id; int team ])
      (List.sort_uniq compare change.teams)
  in
  let+ () =
    Lwt_list.iter_s
      (fun id ->
        exec db "UPDATE LeagueTransaction SET rolledBackById=? WHERE id=?"
          [ int audit_id; int id ])
      change.supersedes
  in
  audit_id

let write_result ?(undoable = true) id data =
  Json.obj
    [
      ("data", data); ("auditId", Json.int id); ("undoable", Json.bool undoable);
    ]

let find_audit db id =
  let+ values = Feed.entries ~admin:true db "x.id = ?" [ int id ] in
  single values

let prune office db =
  Lwt.catch
    (fun () ->
      let* expired =
        transaction ~write:true db (fun db ->
            let* expired =
              rows db [ "id"; "snapshotFile" ]
                {sql|
                  WITH checkpoints AS (
                    SELECT id FROM LeagueTransaction
                    WHERE snapshotFile IS NOT NULL
                      AND kind IN ('SNAPSHOT_CREATED','SIM_RUN','PHASE_CHANGE','SETTINGS_EDIT','DRAFT_RESET','ROLLBACK')
                    ORDER BY id DESC LIMIT ?
                  ), latest AS (
                    SELECT MAX(id) AS id FROM LeagueTransaction
                    WHERE rolledBackById IS NULL AND kind <> 'SNAPSHOT_CREATED'
                  )
                  SELECT id,snapshotFile FROM LeagueTransaction
                  WHERE snapshotFile IS NOT NULL
                    AND id NOT IN (SELECT id FROM checkpoints)
                    AND id IS NOT (SELECT id FROM latest)
                |sql}
                [ int office.snapshot_limit ]
            in
            let+ () =
              Lwt_list.iter_s
                (fun row ->
                  exec db
                    "UPDATE LeagueTransaction SET snapshotFile=NULL WHERE id=?"
                    [ int (League.integer "id" row) ])
                expired
            in
            expired)
      in
      List.iter
        (fun row -> remove_snapshot office (League.string "snapshotFile" row))
        expired;
      Lwt.return_unit)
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
      let apply key =
        Dream.sql req (fun db ->
            let* audit_id, change =
              transaction ~write:true db (fun db ->
                  let* season = League.current db in
                  let* change = handler db season req body in
                  let+ audit_id = audit db season ~actor ~snapshot:key change in
                  (audit_id, change))
            in
            office.invalidate ();
            Lwt.return (audit_id, change))
      in
      Lwt.no_cancel
        (let* audit_id, change =
           without_lost_snapshot office (fun key -> apply (Some key))
         in
         let* () = Dream.sql req (prune office) in
         Http.json ~status (write_result audit_id change.result)))

let overview db =
  let* season = League.current db in
  let* pending_trades =
    scalar_int db
      "SELECT COUNT(*) AS value FROM Trade WHERE seasonId = ? AND status = \
       'PENDING'"
      [ int season.id ]
  in
  let* pending_bids =
    scalar_int db
      {sql|SELECT COUNT(*) AS value FROM FreeAgentBid b JOIN FreeAgent f ON f.id = b.freeAgentId
        WHERE f.seasonId = ? AND b.status = 'PENDING'|sql}
      [ int season.id ]
  in
  let* last_run =
    Feed.entries ~admin:true db
      "x.kind = 'SIM_RUN' AND x.seasonId = ? AND x.rolledBackById IS NULL \
       ORDER BY x.id DESC LIMIT 1"
      [ int season.id ]
  in
  let+ audit = Feed.entries ~admin:true db "1 ORDER BY x.id DESC LIMIT 10" [] in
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

let snapshots db req =
  let limit, offset = Input.page req in
  let+ items =
    Feed.entries ~admin:true db
      "x.snapshotFile IS NOT NULL ORDER BY x.id DESC LIMIT ? OFFSET ?"
      [ int (limit + 1); int offset ]
  in
  League.page [] "snapshots" limit offset items

let snapshot_info db id =
  let* entry = find_audit db id in
  if not (League.boolean "hasSnapshot" entry) then
    Error.not_found "That recovery point is unavailable.";
  let+ affected =
    Feed.entries ~admin:true db
      {sql|x.id > ? OR (x.id = ? AND x.kind <> 'SNAPSHOT_CREATED')
           ORDER BY x.id DESC|sql}
      [ int id; int id ]
  in
  Json.obj [ ("snapshot", entry); ("affectedEntries", Json.list affected) ]

let manual_snapshot office req body =
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.require "reason" Input.note body in
  write_lock office (fun () ->
      Lwt.no_cancel
        (let* audit_id, entry =
           without_lost_snapshot office (fun key ->
               Dream.sql req (fun db ->
                   transaction ~write:true db (fun db ->
                       let* season = League.current db in
                       let change =
                         change ~kind:"SNAPSHOT_CREATED" ~summary:reason
                           Json.null
                       in
                       let* audit_id =
                         audit db season ~actor:(Input.actor body)
                           ~snapshot:(Some key) change
                       in
                       let+ entry = find_audit db audit_id in
                       (audit_id, entry))))
         in
         let* () = Dream.sql req (prune office) in
         Http.json ~status:`Created
           (write_result ~undoable:false audit_id entry)))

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
        {sql|SELECT json_quote(m.name) FROM pragma_table_info(?, 'main') m
          JOIN pragma_table_info(?, 'checkpoint') s ON s.name=m.name
          ORDER BY m.cid|sql}
        [ text table; text table ]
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
          LEFT JOIN Trade t ON t.id = a.tradeId LEFT JOIN DraftPick p ON p.id = a.draftPickId
          LEFT JOIN FreeAgentBid b ON b.id = a.freeAgentBidId LEFT JOIN ExpansionPick e ON e.id = a.expansionPickId
          WHERE a.id = LeagueTransaction.id)
      |sql}
      []
  in
  exec db "DROP TABLE pre_restore_audit" []

let rollback office req ~undo =
  let entry_id = Input.param_id req in
  let* body = Http.body req in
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
        (Dream.sql req (fun db ->
             let* key =
               scalar db
                 "SELECT snapshotFile AS value FROM LeagueTransaction WHERE id \
                  = ?"
                 [ int entry_id ]
             in
             let key =
               match key with
               | `String key -> key
               | _ -> Error.not_found "That recovery point is unavailable."
             in
             let path = checkpoint_path office key in
             if not (snapshot_exists path) then
               Error.not_found "The snapshot file is unavailable.";
             let* () =
               if undo then (
                 let+ latest =
                   scalar_int db
                     {sql|SELECT COALESCE(MAX(id),0) AS value FROM LeagueTransaction
                       WHERE rolledBackById IS NULL AND kind <> 'SNAPSHOT_CREATED'|sql}
                     []
                 in
                 if latest <> entry_id then
                   Error.conflict "Only the latest change can be undone.")
               else Lwt.return_unit
             in
             let* id, status =
               without_lost_snapshot office (fun rescue_key ->
                   let* () =
                     exec db "ATTACH DATABASE ? AS checkpoint" [ text path ]
                   in
                   let* id, status =
                     Lwt.finalize
                       (fun () ->
                         transaction ~write:true db (fun db ->
                             let* before = League.current db in
                             let* () = restore_state db in
                             let* restored = League.current db in
                             let status = League.status restored in
                             let change =
                               change ~kind:"ROLLBACK" ~summary:reason
                                 ~before:(League.status before) ~after:status
                                 ~reverts:entry_id status
                             in
                             let* id =
                               audit db restored ~actor:(Input.actor body)
                                 ~snapshot:(Some rescue_key) change
                             in
                             let* () =
                               exec db
                                 {sql|UPDATE LeagueTransaction SET rolledBackById = ?
                             WHERE id < ? AND NOT EXISTS (SELECT 1 FROM checkpoint.LeagueTransaction saved
                               WHERE saved.id = LeagueTransaction.id)|sql}
                                 [ int id; int id ]
                             in
                             let+ () =
                               exec db
                                 {sql|UPDATE LeagueTransaction SET rolledBackById =
                             (SELECT saved.rolledBackById FROM checkpoint.LeagueTransaction saved WHERE saved.id = LeagueTransaction.id)
                             WHERE EXISTS (SELECT 1 FROM checkpoint.LeagueTransaction saved WHERE saved.id = LeagueTransaction.id)|sql}
                                 []
                             in
                             (id, status)))
                       (fun () -> exec db "DETACH DATABASE checkpoint" [])
                   in
                   office.invalidate ();
                   Lwt.return (id, status))
             in
             let* () = prune office db in
             Http.json (write_result id status))))
