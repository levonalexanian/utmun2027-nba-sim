let expansion_teams = [ "LVJ"; "SEA" ]

let load ~seed_dir team =
  let rosters = Inputs.opening_rosters seed_dir in
  let legacy =
    List.sort_uniq String.compare
      (List.map (fun (_, (a : Inputs.assignment)) -> a.team) rosters)
  in
  (match team with
  | Some team when not (List.mem team legacy || List.mem team expansion_teams)
    ->
      raise (Inputs.Error ("Unknown TEAM " ^ team))
  | _ -> ());
  ( rosters,
    legacy,
    Inputs.seed_inputs ~seed_dir rosters legacy expansion_teams team )

let require_database db_path =
  if not (Sys.file_exists db_path && not (Sys.is_directory db_path)) then
    raise (Inputs.Error "DB_PATH must point to an existing migrated database")

let apply ~seed_dir ~db_path =
  require_database db_path;
  let rosters, _, inputs = load ~seed_dir None in
  Sql.with_db db_path (fun db ->
      Sql.exec db "PRAGMA foreign_keys = ON";
      League.apply db ~seed_dir inputs rosters);
  Printf.printf
    "Processed opening league data, %d player files and %d draft-pick files.\n"
    (List.length inputs.people)
    (List.length inputs.picks)

let check ~seed_dir ~db_path ~mode ~team =
  require_database db_path;
  if team <> None && mode = `Full then
    raise (Inputs.Error "TEAM can only be used in partial mode");
  let rosters, legacy, inputs = load ~seed_dir team in
  Sql.with_db ~read_only:true db_path (fun db ->
      Sql.exec db "BEGIN";
      let errors =
        Check.run db ~seed_dir inputs rosters legacy expansion_teams mode team
      in
      if errors <> [] then raise (Inputs.Error (String.concat "\n" errors));
      Printf.printf
        "Seed check passed (%s%s, %d player files and %d draft-pick files).\n"
        (match mode with `Full -> "full" | `Partial -> "partial")
        (match team with Some team -> ", " ^ team | None -> "")
        (List.length inputs.people)
        (List.length inputs.picks);
      if mode = `Full then begin
        Audit.run db ~seed_dir;
        print_endline
          "Seed data audit passed for player facts, prospect boards and draft \
           picks."
      end;
      Sql.exec db "COMMIT")

let sources ~seed_dir = print_string (Provenance.sources_tsv seed_dir)

let rotation ~seed_dir ~source_dir ~check =
  let path = Filename.concat seed_dir "opening-rosters.tsv" in
  let manifest = Text.read_utf8 path in
  let expected = Rotation.rotation manifest source_dir in
  if not check then (
    print_string expected;
    true)
  else if expected = manifest then (
    print_endline "Opening roster order matches the pinned rotation data.";
    true)
  else begin
    let rec first_difference index = function
      | a :: rest_a, b :: rest_b when a = b ->
          first_difference (index + 1) (rest_a, rest_b)
      | a :: _, b :: _ ->
          Printf.eprintf "Line %d: manifest has %S, the pinned data gives %S\n"
            index a b
      | [], b :: _ ->
          Printf.eprintf "Line %d: the pinned data adds %S\n" index b
      | a :: _, [] ->
          Printf.eprintf "Line %d: the pinned data drops %S\n" index a
      | [], [] -> ()
    in
    first_difference 1 (Text.lines manifest, Text.lines expected);
    false
  end
