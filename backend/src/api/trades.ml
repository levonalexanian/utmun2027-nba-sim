open Db
open Engine.Phase

type participant = { abbr : string; signed : bool }
type asset_kind = Player of string | Pick of int
type asset = { from_team : string; to_team : string; kind : asset_kind }

type proposal = {
  participants : participant list;
  assets : asset list;
  notes : string option;
}

let statuses = [ "PENDING"; "APPROVED"; "REJECTED"; "REVERTED" ]

let parse ?(fields = []) body =
  let body =
    Input.object_ ~allow_actor:true
      ("participants" :: "assets" :: "notes" :: fields)
      "body" body
  in
  let participant name json =
    let obj = Input.object_ [ "team"; "signed" ] name json in
    let abbr = Input.require ~at:name "team" Input.team_field obj in
    let signed = Input.require ~at:name "signed" Input.a_bool obj in
    { abbr; signed }
  in
  let asset name json =
    let obj =
      Input.object_ [ "fromTeam"; "toTeam"; "playerSlug"; "pickId" ] name json
    in
    let from_team = Input.require ~at:name "fromTeam" Input.team_field obj in
    let to_team = Input.require ~at:name "toTeam" Input.team_field obj in
    if from_team = to_team then
      Error.invalid ~field:name
        "A trade asset must move between different teams.";
    let kind =
      match
        ( Input.optional ~at:name "playerSlug" Input.slug_field obj,
          Input.optional ~at:name "pickId" Input.positive_int_field obj )
      with
      | Some slug, None -> Player slug
      | None, Some id -> Pick id
      | _ ->
          Error.invalid ~field:name
            "An asset requires exactly one playerSlug or pickId."
    in
    { from_team; to_team; kind }
  in
  let participants =
    Input.require "participants" (Input.an_array ~max:3 participant) body
  in
  let teams =
    List.map (fun team -> team.abbr) participants |> Input.unique "participants"
  in
  if List.length participants < 2 then
    Error.invalid ~field:"participants" "A trade requires two or three teams.";
  let assets = Input.require "assets" (Input.an_array ~max:64 asset) body in
  let _ = List.map (fun asset -> asset.kind) assets |> Input.unique "assets" in
  if assets = [] then
    Error.invalid ~field:"assets" "A trade requires at least one asset.";
  List.iteri
    (fun i asset ->
      List.iter
        (fun (field, team) ->
          if not (List.mem team teams) then
            Error.invalid
              ~field:(Printf.sprintf "assets[%d].%s" i field)
              "Every asset must move between teams included on the trade.")
        [ ("fromTeam", asset.from_team); ("toTeam", asset.to_team) ])
    assets;
  List.iteri
    (fun i team ->
      if
        not
          (List.exists
             (fun asset -> asset.to_team = team || asset.from_team = team)
             assets)
      then
        Error.invalid
          ~field:(Printf.sprintf "participants[%d].team" i)
          ("At least one asset must move to or from " ^ team ^ "."))
    teams;
  { participants; assets; notes = Input.optional "notes" Input.note body }

type resolved = {
  asset : asset;
  entity_id : int;
  salary : int;
  spot : Json.t option;
}

type category = Timing | Ownership | Limit | Signature | Required

type issue = {
  code : string;
  message : string;
  team : string option;
  category : category;
}

type trade_action = Submit | Approve of bool | Revert

let blocks action issue =
  match action with
  | Submit -> List.mem issue.category [ Timing; Ownership ]
  | Approve true -> issue.category <> Limit
  | Approve false | Revert -> true

let issue ?team ?(category = Required) code message =
  { code; message; team; category }

let issue_json issue =
  Json.obj
    [
      ("code", Json.string issue.code);
      ("message", Json.string issue.message);
      ("team", Json.option Json.string issue.team);
      ("overridable", Json.bool (issue.category = Limit));
    ]

let player_assets db season slugs =
  rows ~booleans:[ "isStarter" ] db
    [
      "id";
      "slug";
      "name";
      "owner";
      "salary";
      "teamId";
      "rotationOrder";
      "isStarter";
      "targetMinutes";
    ]
    ({sql|
      SELECT p.id,p.slug,p.name,t.abbreviation AS owner,c.salaryCost AS salary,r.teamId,r.rotationOrder,r.isStarter,r.targetMinutes
      FROM Player p LEFT JOIN RosterSpot r ON r.playerId=p.id
      LEFT JOIN Team t ON t.id=r.teamId LEFT JOIN PlayerContract c ON c.playerId=p.id
        AND
    |sql}
    ^ Engine.Contract.effective ~contract:"c" ~year:"?"
    ^ {sql| WHERE p.slug IN (SELECT value FROM json_each(?)) |sql})
    [
      int season.League.year;
      int season.year;
      text (Json.to_string (Json.strings slugs));
    ]

let pick_assets db ids =
  rows db
    [ "id"; "owner"; "status"; "year" ]
    {sql|
      SELECT p.id,t.abbreviation AS owner,p.status,p.draftYear AS year
      FROM DraftPick p LEFT JOIN Team t ON t.id=p.ownerTeamId
      WHERE p.id IN (SELECT value FROM json_each(?))
    |sql}
    [ text (Json.to_string (Json.ints ids)) ]

let resolve db season proposal =
  let slugs =
    List.filter_map
      (fun asset ->
        match asset.kind with Player slug -> Some slug | _ -> None)
      proposal.assets
  in
  let pick_ids =
    List.filter_map
      (fun asset -> match asset.kind with Pick id -> Some id | _ -> None)
      proposal.assets
  in
  let* players = player_assets db season slugs in
  let+ picks = pick_assets db pick_ids in
  List.partition_map
    (fun (index, asset) ->
      let reject label =
        Either.Right
          (issue ~team:asset.from_team ~category:Ownership "ASSET_UNAVAILABLE"
             (label ^ " is unavailable or is no longer controlled by "
            ^ asset.from_team ^ "."))
      in
      let belongs row = Json.get "owner" row = Json.string asset.from_team in
      match asset.kind with
      | Player slug -> (
          match
            List.find_opt (fun row -> League.string "slug" row = slug) players
          with
          | Some row when belongs row && Json.get "salary" row <> Json.null ->
              Either.Left
                {
                  asset;
                  entity_id = League.integer "id" row;
                  salary = League.integer "salary" row;
                  spot =
                    Some
                      (Json.obj
                         (("playerId", Json.get "id" row)
                         :: List.map
                              (fun key -> (key, Json.get key row))
                              [
                                "teamId";
                                "rotationOrder";
                                "isStarter";
                                "targetMinutes";
                              ]));
                }
          | Some row -> reject (League.string "name" row)
          | None ->
              Error.invalid
                ~field:(Printf.sprintf "assets[%d].playerSlug" index)
                ("Unknown player " ^ slug ^ "."))
      | Pick pick_id -> (
          match
            List.find_opt (fun row -> League.integer "id" row = pick_id) picks
          with
          | Some row
            when belongs row
                 && League.string "status" row = "AVAILABLE"
                 && League.integer "year" row >= season.year ->
              Either.Left
                { asset; entity_id = pick_id; salary = 0; spot = None }
          | Some _ -> reject (Printf.sprintf "Pick %d" pick_id)
          | None ->
              Error.invalid
                ~field:(Printf.sprintf "assets[%d].pickId" index)
                (Printf.sprintf "Unknown pick %d." pick_id)))
    (List.mapi (fun i asset -> (i, asset)) proposal.assets)

let teams = League.team_directory

let team_projection season caps teams assets healthy participant =
  let abbr = participant.abbr in
  let id = List.assoc abbr teams in
  let roster_before, cap_before = List.assoc id caps in
  let players =
    List.filter
      (fun item ->
        match item.asset.kind with Player _ -> true | Pick _ -> false)
      assets
  in
  let incoming = List.filter (fun item -> item.asset.to_team = abbr) players in
  let outgoing =
    List.filter (fun item -> item.asset.from_team = abbr) players
  in
  let salary items =
    List.fold_left (fun sum item -> sum + item.salary) 0 items
  in
  let cap_after = cap_before + salary incoming - salary outgoing in
  let roster_after =
    roster_before + List.length incoming - List.length outgoing
  in
  let is_healthy item =
    List.mem item.entity_id (List.assoc item.asset.from_team healthy)
  in
  let healthy_before = List.length (List.assoc abbr healthy) in
  let healthy_after =
    healthy_before
    + List.length (List.filter is_healthy incoming)
    - List.length (List.filter is_healthy outgoing)
  in
  let issues =
    List.filter_map Fun.id
      [
        (if
           League.worsens_lineup season ~before:healthy_before
             ~after:healthy_after
         then
           Some
             (issue ~team:abbr "LINEUP_UNAVAILABLE"
                (abbr
               ^ " would have fewer than five healthy players with active \
                  contracts."))
         else None);
        (if cap_after > season.League.salary_cap && cap_after > cap_before then
           Some
             (issue ~team:abbr ~category:Limit "CAP_EXCEEDED"
                (Printf.sprintf "%s would exceed its salary cap by %d." abbr
                   (cap_after - season.salary_cap)))
         else None);
        (if
           (roster_after < season.roster_min && roster_after < roster_before)
           || (roster_after > season.roster_max && roster_after > roster_before)
         then
           Some
             (issue ~team:abbr ~category:Limit "ROSTER_LIMIT"
                (Printf.sprintf
                   "%s would have %d players, outside the %d–%d range." abbr
                   roster_after season.roster_min season.roster_max))
         else None);
        (if List.exists (fun item -> item.salary > season.max_salary) incoming
         then
           Some
             (issue ~team:abbr "MAX_SALARY"
                (abbr ^ " would receive a player above the individual maximum."))
         else None);
      ]
  in
  let result =
    Json.(
      obj
        [
          ("team", string abbr);
          ("capBefore", int cap_before);
          ("capAfter", int cap_after);
          ("salaryCap", int season.salary_cap);
          ("rosterBefore", int roster_before);
          ("rosterAfter", int roster_after);
          ("rosterMin", int season.roster_min);
          ("rosterMax", int season.roster_max);
        ])
  in
  (result, issues)

type validation = {
  team_ids : (string * int) list;
  resolved : resolved list;
  issues : issue list;
  details : Json.t;
}

let validate ?(reversal = false) db season proposal =
  let* team_ids = teams db in
  let team_ids =
    List.mapi
      (fun i p ->
        match List.assoc_opt p.abbr team_ids with
        | Some id -> (p.abbr, id)
        | None ->
            Error.invalid
              ~field:(Printf.sprintf "participants[%d].team" i)
              ("Unknown trade team " ^ p.abbr ^ "."))
      proposal.participants
  in
  let* resolved, structural = resolve db season proposal in
  let+ projected, finances =
    if structural <> [] then Lwt.return ([], [])
    else
      let* caps = League.caps db season in
      let+ healthy =
        Lwt_list.map_s
          (fun (abbr, id) ->
            let+ players =
              if League.playable season then League.healthy_roster db season id
              else Lwt.return []
            in
            (abbr, players))
          team_ids
      in
      List.map
        (team_projection season caps team_ids resolved healthy)
        proposal.participants
      |> List.split
  in
  let signatures =
    List.filter_map
      (fun participant ->
        if participant.signed then None
        else
          Some
            (issue ~team:participant.abbr ~category:Signature
               "MISSING_SIGNATURE"
               (participant.abbr ^ " has not signed.")))
      proposal.participants
  in
  let phase_issues =
    match season.League.phase with
    | (Expansion_draft | Complete)
      when season.phase = Expansion_draft || not reversal ->
        [
          issue ~category:Timing "INVALID_PHASE"
            "Assets cannot be moved by trade in this phase.";
        ]
    | _ -> []
  in
  let deadline_issues =
    if
      (not reversal)
      && (season.deadline || List.mem season.phase [ Play_in; Playoffs ])
    then
      [
        issue ~category:Timing "TRADE_DEADLINE" "The trade deadline has passed.";
      ]
    else []
  in
  let issues =
    phase_issues @ deadline_issues @ structural @ List.concat finances
    @ signatures
  in
  let details =
    Json.obj
      [
        ("valid", Json.bool (issues = []));
        ("issues", Json.list (List.map issue_json issues));
        ("teams", Json.list projected);
      ]
  in
  { team_ids; resolved; issues; details }

let validation_version validation =
  Digestif.SHA256.(digest_string (Json.to_string validation.details) |> to_hex)

let validation_details validation =
  Json.extend validation.details
    [
      ("validationVersion", Json.string (validation_version validation));
      ( "canSubmit",
        Json.bool (not (List.exists (blocks Submit) validation.issues)) );
    ]

let check action validation =
  match List.find_opt (blocks action) validation.issues with
  | None -> ()
  | Some issue ->
      Error.conflict ~code:"TRADE_INVALID"
        ~details:(validation_details validation)
        issue.message

let select_fields =
  [
    "id";
    "seasonYear";
    "status";
    "notes";
    "decisionNotes";
    "createdAt";
    "decidedAt";
    "revertedAt";
    "participants";
    "assets";
  ]

let select db where args =
  rows
    ~json:[ "participants"; "assets" ]
    db select_fields
    ("SELECT x.id,s.startYear AS seasonYear,x.status,x.notes,x.decisionNotes,"
   ^ timestamp "x.createdAt" ^ " AS createdAt," ^ timestamp "x.decidedAt"
   ^ " AS decidedAt," ^ timestamp "x.revertedAt" ^ " AS revertedAt,"
   ^ {sql|
       (SELECT json_group_array(json(item)) FROM (
         SELECT json_object('team', t.abbreviation, 'signed', json(CASE WHEN tp.signedAt IS NULL THEN 'false' ELSE 'true' END)) AS item
         FROM TradeParticipant tp JOIN Team t ON t.id=tp.teamId WHERE tp.tradeId=x.id ORDER BY tp.slot
       )) AS participants,
       (SELECT json_group_array(json(item)) FROM (
         SELECT CASE WHEN a.playerId IS NULL
           THEN json_object('fromTeam',f.abbreviation,'toTeam',r.abbreviation,'pickId',a.draftPickId,
             'year',d.draftYear,'round',d.round,'originalTeam',o.abbreviation,
             'pickNumber',d.pickNumber,'protectionNotes',d.protectionNotes,'resolutionNotes',d.resolutionNotes)
           ELSE json_object('fromTeam',f.abbreviation,'toTeam',r.abbreviation,'playerSlug',p.slug,'playerName',p.name) END AS item
         FROM TradeAsset a JOIN Team f ON f.id=a.fromTeamId JOIN Team r ON r.id=a.toTeamId
         LEFT JOIN Player p ON p.id=a.playerId LEFT JOIN DraftPick d ON d.id=a.draftPickId
         LEFT JOIN Team o ON o.id=d.originalTeamId WHERE a.tradeId=x.id ORDER BY a.id
       )) AS assets FROM Trade x JOIN SimSeason s ON s.id=x.seasonId WHERE
     |sql}
   ^ where)
    args

let get db id =
  let+ rows = select db "x.id=?" [ int id ] in
  resource "That trade does not exist." rows

let read db req =
  let status = Input.query req "status" (Input.choice "status" statuses) in
  let limit, offset = Input.page req in
  let* season = League.current db in
  let+ trades =
    select db
      "x.seasonId=? AND (? IS NULL OR x.status=?) ORDER BY x.id DESC LIMIT ? \
       OFFSET ?"
      [
        int season.id;
        option text status;
        option text status;
        int (limit + 1);
        int offset;
      ]
  in
  League.page [] "trades" limit offset trades

let stored_proposal trade =
  let participants = Json.get "participants" trade |> Json.as_list in
  let assets = Json.get "assets" trade |> Json.as_list in
  let notes = Json.get "notes" trade in
  {
    participants =
      List.map
        (fun row ->
          {
            abbr = League.string "team" row;
            signed = League.boolean "signed" row;
          })
        participants;
    assets =
      List.map
        (fun row ->
          let kind =
            match (Json.get "playerSlug" row, Json.get "pickId" row) with
            | `String slug, `Null -> Player slug
            | `Null, `Int id -> Pick id
            | _ -> failwith "Invalid stored trade asset"
          in
          {
            from_team = League.string "fromTeam" row;
            to_team = League.string "toTeam" row;
            kind;
          })
        assets;
    notes = (match notes with `String notes -> Some notes | _ -> None);
  }

let validate_request db season _req body =
  let+ validation = validate db season (parse body) in
  validation_details validation

let participant_rows db validation trade_id participants =
  Lwt_list.iteri_s
    (fun index participant ->
      exec db
        ("INSERT INTO TradeParticipant(tradeId,teamId,slot,signedAt) VALUES \
          (?,?,?,CASE WHEN ? THEN " ^ now ^ " END)")
        [
          int trade_id;
          int (List.assoc participant.abbr validation.team_ids);
          int (index + 1);
          bool participant.signed;
        ])
    participants

let insert db season proposal validation =
  let* () =
    exec db
      ("INSERT INTO Trade(seasonId,notes,createdAt) VALUES (?,?," ^ now ^ ")")
      [ int season.League.id; option text proposal.notes ]
  in
  let* trade_id = id db in
  let* () = participant_rows db validation trade_id proposal.participants in
  let+ () =
    Lwt_list.iter_s
      (fun item ->
        let player, pick =
          match item.asset.kind with
          | Player _ -> (int item.entity_id, Null)
          | Pick _ -> (Null, int item.entity_id)
        in
        exec db
          "INSERT INTO \
           TradeAsset(tradeId,fromTeamId,toTeamId,playerId,draftPickId) VALUES \
           (?,?,?,?,?)"
          [
            int trade_id;
            int (List.assoc item.asset.from_team validation.team_ids);
            int (List.assoc item.asset.to_team validation.team_ids);
            player;
            pick;
          ])
      validation.resolved
  in
  trade_id

let submit db season _req body =
  let proposal = parse body in
  let* validation = validate db season proposal in
  check Submit validation;
  let* trade_id = insert db season proposal validation in
  let+ result = get db trade_id in
  Office.change ~kind:Trade_pending ~trade:trade_id
    ~teams:(List.map snd validation.team_ids)
    ~summary:"Saved a pending trade." ~after:result result

let expire_pending db season =
  exec db
    ("UPDATE Trade SET status='REJECTED',decisionNotes='The season has \
      ended.',decidedAt=" ^ now ^ " WHERE seasonId=? AND status='PENDING'")
    [ int season.League.id ]

let ensure db season trade_id status =
  let+ row = get db trade_id in
  if League.integer "seasonYear" row <> season.League.year then
    Error.conflict "This trade belongs to another season.";
  if League.string "status" row <> status then
    Error.conflict ("The trade must be " ^ String.lowercase_ascii status ^ ".");
  row

let move ?(spots = []) db season validation =
  Lwt_list.iter_s
    (fun item ->
      let team = List.assoc item.asset.to_team validation.team_ids in
      match item.asset.kind with
      | Player _ -> (
          let player = item.entity_id in
          match List.assoc_opt player spots with
          | None -> League.move_roster db ~team ~player
          | Some spot ->
              let from_team =
                List.assoc item.asset.from_team validation.team_ids
              in
              League.restore_roster db season ~player ~from_team ~to_team:team
                spot)
      | Pick _ ->
          exec db "UPDATE DraftPick SET ownerTeamId=? WHERE id=?"
            [ int team; int item.entity_id ])
    validation.resolved

let validate_approval db season proposal reason body =
  let+ validation = validate db season proposal in
  (match
     Input.optional "validationVersion" (Input.string_field ~max:64) body
   with
  | Some expected when expected <> validation_version validation ->
      Error.conflict ~code:"TRADE_CHANGED"
        "The trade checks changed. Review the current exceptions before \
         approving."
  | _ -> ());
  check (Approve (Option.is_some reason)) validation;
  (validation, if validation.issues = [] then None else reason)

let movements ~reverse trade =
  Json.get "assets" trade |> Json.as_list
  |> List.map (fun row ->
      let name =
        match Json.get "playerName" row with
        | `String name -> name
        | _ ->
            Printf.sprintf "%s %d round %d pick"
              (League.string "originalTeam" row)
              (League.integer "year" row)
              (League.integer "round" row)
      in
      let source = League.string "fromTeam" row
      and dest = League.string "toTeam" row in
      let source, dest = if reverse then (dest, source) else (source, dest) in
      Printf.sprintf "%s from %s to %s" name source dest)
  |> String.concat ", "

let approve_trade db season trade_id validation reason before =
  let* () =
    match before with
    | None -> Lwt.return_unit
    | Some _ ->
        exec db
          ("UPDATE TradeParticipant SET signedAt=" ^ now
         ^ " WHERE tradeId=? AND signedAt IS NULL")
          [ int trade_id ]
  in
  let spots = List.filter_map (fun item -> item.spot) validation.resolved in
  let* () = move db season validation in
  let* () =
    exec db
      ("UPDATE Trade SET status='APPROVED',decidedAt=" ^ now
     ^ ",decisionNotes=? WHERE id=?")
      [ option text reason; int trade_id ]
  in
  let+ trade = get db trade_id in
  let result = Json.extend trade [ ("checklist", Json.get "assets" trade) ] in
  let summary =
    "Approved a trade moving "
    ^ movements ~reverse:false trade
    ^ "."
    ^ Option.fold ~none:""
        ~some:(fun reason -> " Override reason: " ^ reason)
        reason
  in
  Office.change ~kind:Trade_approved ~trade:trade_id
    ~teams:(List.map snd validation.team_ids)
    ~public:true ~summary
    ~before:
      (Json.extend
         (Option.value ~default:(Json.obj []) before)
         [ ("rosterSpots", Json.list spots) ])
    ~after:trade result

let approve_new db season _req body =
  let proposal = parse ~fields:[ "overrideReason"; "validationVersion" ] body in
  let reason = Input.optional "overrideReason" Input.note body in
  let* validation, reason = validate_approval db season proposal reason body in
  let* trade_id = insert db season proposal validation in
  approve_trade db season trade_id validation reason None

let approve db season req body =
  let body =
    Input.object_ ~allow_actor:true
      [ "signatures"; "overrideReason"; "validationVersion" ]
      "body" body
  in
  let trade_id = Input.param_id req in
  let* before = ensure db season trade_id "PENDING" in
  let proposal = stored_proposal before in
  let signatures =
    Input.optional "signatures" (Input.an_array ~max:3 Input.team_field) body
  in
  let proposal =
    match signatures with
    | None -> proposal
    | Some signed ->
        let signed = Input.unique "signatures" signed in
        List.iter
          (fun abbr ->
            if not (List.exists (fun p -> p.abbr = abbr) proposal.participants)
            then
              Error.invalid ~field:"signatures"
                "Every signature must belong to a trade participant.")
          signed;
        {
          proposal with
          participants =
            List.map
              (fun p -> { p with signed = List.mem p.abbr signed })
              proposal.participants;
        }
  in
  let reason = Input.optional "overrideReason" Input.note body in
  let* validation, reason = validate_approval db season proposal reason body in
  approve_trade db season trade_id validation reason (Some before)

let reject_trade db season req body =
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.optional "reason" Input.note body in
  let trade_id = Input.param_id req in
  let* before = ensure db season trade_id "PENDING" in
  let* () =
    exec db
      ("UPDATE Trade SET status='REJECTED',decidedAt=" ^ now
     ^ ",decisionNotes=? WHERE id=?")
      [ option text reason; int trade_id ]
  in
  let* teams =
    query db "SELECT json_quote(teamId) FROM TradeParticipant WHERE tradeId=?"
      [ int trade_id ]
  in
  let+ result = get db trade_id in
  Office.change ~kind:Trade_rejected ~trade:trade_id
    ~teams:(List.map Json.as_int teams)
    ~summary:"Rejected a trade." ~before ~after:result result

let revert db season req body =
  let body = Input.object_ ~allow_actor:true [ "reason" ] "body" body in
  let reason = Input.require "reason" Input.note body in
  let trade_id = Input.param_id req in
  let* before = ensure db season trade_id "APPROVED" in
  let proposal = stored_proposal before in
  let* original =
    one ~json:[ "before" ] db [ "id"; "before" ]
      {sql|SELECT id,"before" FROM LeagueTransaction WHERE tradeId=? AND
       kind='TRADE_APPROVED' AND isPublic=1 AND rolledBackById IS NULL ORDER BY id DESC LIMIT 1|sql}
      [ int trade_id ]
  in
  let original_id = League.integer "id" original in
  let* later_edit =
    maybe db [ "id" ]
      ({sql|SELECT a.id FROM LeagueTransaction a
      JOIN TradeAsset asset ON asset.playerId=a.playerId AND asset.tradeId=?
      WHERE a.id>? AND a.kind IN ('PLAYER_RELEASED','FREE_AGENT_SIGNED','ROSTER_EDIT','CONTRACT_EDIT') AND |sql}
     ^ Audit_sql.unreversed "a" ^ " ORDER BY a.id LIMIT 1")
      [ int trade_id; int original_id ]
  in
  Option.iter
    (fun row ->
      Error.conflict ~code:"TRADE_DEPENDENCY"
        ~details:(Json.obj [ ("auditId", Json.get "id" row) ])
        "A later roster or contract change depends on this trade.")
    later_edit;
  let* dependency =
    maybe db [ "tradeId" ]
      ({sql|SELECT a.tradeId FROM LeagueTransaction a
        JOIN Trade t ON t.id=a.tradeId AND t.status='APPROVED'
        WHERE a.id>? AND a.kind='TRADE_APPROVED' AND |sql}
     ^ Audit_sql.unreversed "a"
     ^ {sql| AND EXISTS (
            SELECT 1 FROM TradeAsset later JOIN TradeAsset earlier
              ON earlier.playerId=later.playerId OR earlier.draftPickId=later.draftPickId
            WHERE later.tradeId=a.tradeId AND earlier.tradeId=?)
        ORDER BY a.id LIMIT 1|sql}
      )
      [ int original_id; int trade_id ]
  in
  Option.iter
    (fun row ->
      let dependent = League.integer "tradeId" row in
      Error.conflict ~code:"TRADE_DEPENDENCY"
        ~details:Json.(obj [ ("tradeId", int dependent) ])
        (Printf.sprintf "Trade %d moved an asset from this trade." dependent))
    dependency;
  let assets =
    List.map
      (fun asset ->
        { asset with from_team = asset.to_team; to_team = asset.from_team })
      proposal.assets
  in
  let* validation =
    validate ~reversal:true db season { proposal with assets }
  in
  check Revert validation;
  let spots =
    match Json.get "rosterSpots" (Json.get "before" original) with
    | `List rows ->
        List.map (fun row -> (League.integer "playerId" row, row)) rows
    | _ -> []
  in
  let* () =
    Lwt_list.iter_s
      (fun (player, _) ->
        exec db
          "UPDATE RosterSpot SET \
           rotationOrder=NULL,isStarter=0,targetMinutes=NULL WHERE playerId=?"
          [ int player ])
      spots
  in
  let* () = move ~spots db season validation in
  let* () =
    exec db
      ("UPDATE Trade SET status='REVERTED',revertedAt=" ^ now
     ^ ",decisionNotes=? WHERE id=?")
      [ text reason; int trade_id ]
  in
  let+ result = get db trade_id in
  Office.change ~kind:Trade_reverted ~trade:trade_id ~reverts:original_id
    ~teams:(List.map snd validation.team_ids)
    ~public:true
    ~summary:
      ("Reversed a trade moving "
      ^ movements ~reverse:true result
      ^ ". " ^ reason)
    ~before ~after:result result
