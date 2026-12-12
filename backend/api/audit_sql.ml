let active alias = alias ^ ".rolledBackById IS NULL"

let no_reversal alias =
  "NOT EXISTS (SELECT 1 FROM LeagueTransaction reversal WHERE \
   reversal.revertsId=" ^ alias ^ ".id AND " ^ active "reversal" ^ ")"

let unreversed alias = active alias ^ " AND " ^ no_reversal alias

let generated_injury alias =
  "(" ^ alias ^ ".kind='INJURY_EDIT' AND json_extract(" ^ alias
  ^ ".\"after\",'$.sourceAuditId') IS NOT NULL)"

let reversible alias =
  active alias ^ " AND " ^ alias ^ ".kind<>'SNAPSHOT_CREATED' AND NOT "
  ^ generated_injury alias

let retained_checkpoint_kinds =
  List.map
    (fun kind -> "'" ^ Engine.Audit_kind.to_string kind ^ "'")
    Engine.Audit_kind.checkpoints
  |> String.concat ","
