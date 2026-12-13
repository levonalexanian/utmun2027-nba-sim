type result = { applied_names : string list; head : string }

exception Error of string

val run : db_path:string -> migrations_dir:string -> result

val run_with_journal_hook :
  on_journal_busy:(unit -> unit) ->
  db_path:string ->
  migrations_dir:string ->
  result

val inspect_checkpoint : db_path:string -> migrations_dir:string -> bool

type status = { applied : string list; pending : string list }

val status : db_path:string -> migrations_dir:string -> status

val use_rollback_journal : db_path:string -> unit
(** Leaves a closed database without WAL sidecars for offline tools. *)
