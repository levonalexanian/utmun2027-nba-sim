let usage =
  "Usage: nba-seed apply | check | sources | rotation --source-dir DIR \
   [--check]"

let env name = match Sys.getenv_opt name with Some "" -> None | value -> value

let required name =
  match env name with
  | Some value -> value
  | None ->
      prerr_endline (name ^ " must be set");
      exit 1

let run () =
  let seed_dir = required "SEED_DIR" in
  match List.tl (Array.to_list Sys.argv) with
  | [ "apply" ] -> Seed.Main.apply ~seed_dir ~db_path:(required "DB_PATH")
  | [ "check" ] ->
      let mode =
        match env "SEED_CHECK_MODE" with
        | None | Some "partial" -> `Partial
        | Some "full" -> `Full
        | Some _ ->
            prerr_endline "SEED_CHECK_MODE must be partial or full";
            exit 1
      in
      Seed.Main.check ~seed_dir ~db_path:(required "DB_PATH") ~mode
        ~team:(env "TEAM")
  | [ "sources" ] -> Seed.Main.sources ~seed_dir
  | "rotation" :: arguments ->
      let rec parse source_dir check = function
        | "--source-dir" :: dir :: rest -> parse (Some dir) check rest
        | "--check" :: rest -> parse source_dir true rest
        | [] -> (source_dir, check)
        | _ ->
            prerr_endline usage;
            exit 2
      in
      let source_dir, check = parse None false arguments in
      let source_dir =
        match source_dir with
        | Some dir -> dir
        | None ->
            prerr_endline "Pass --source-dir with per100.csv and box_scores.csv";
            exit 2
      in
      if not (Seed.Main.rotation ~seed_dir ~source_dir ~check) then exit 1
  | _ ->
      prerr_endline usage;
      exit 2

let () =
  try run ()
  with
  | Seed.Inputs.Error message
  | Seed.Text.Error message
  | Seed.Sql.Error message
  | Seed.League.Error message
  | Seed.Audit.Error message
  | Seed.Rotation.Error message
  | Sqlite3.Error message
  | Sys_error message
  ->
    prerr_endline message;
    exit 1
