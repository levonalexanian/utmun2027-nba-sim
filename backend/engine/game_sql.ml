let milliseconds value =
  "CAST(ROUND((julianday(" ^ value ^ ") - 2440587.5) * 86400000.0) AS INTEGER)"

let now = milliseconds "'now'"

let regular_final game =
  Printf.sprintf "%s.stage='REGULAR_SEASON' AND %s.status='FINAL'" game game

let published_final game =
  Printf.sprintf "%s.status='FINAL' AND %s.revealedAt IS NOT NULL" game game

let published_regular game =
  regular_final game ^ " AND " ^ game ^ ".revealedAt IS NOT NULL"

let stage_offset ~stage ~regular_length ~play_in_length =
  Printf.sprintf
    "CASE %s WHEN 'REGULAR_SEASON' THEN 0 WHEN 'PLAY_IN' THEN %s ELSE (%s + \
     %s) END"
    stage regular_length regular_length play_in_length

let calendar_offset stage ~regular_length ~play_in_length =
  match stage with
  | Domain.Regular_season -> 0
  | Play_in -> regular_length
  | Playoffs -> regular_length + play_in_length
