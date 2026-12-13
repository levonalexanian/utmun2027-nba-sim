open Value

exception Error of string

let validate valid message = if not valid then raise (Error message)
let expansion_teams = [ "LVJ"; "SEA" ]

(* Matches Python's round(), which rounds halves to even. *)
let round_half_even value =
  let floor = Float.floor value in
  let fraction = value -. floor in
  let rounded =
    if fraction > 0.5 then floor +. 1.
    else if fraction < 0.5 then floor
    else if Float.rem floor 2. = 0. then floor
    else floor +. 1.
  in
  Float.to_int rounded

let prorated days standard =
  round_half_even (Float.of_int (636_435 * days) /. 174.) + standard

let read_rows ~seed_dir file =
  match
    Text.lines (Text.trim_end (Text.read_utf8 (Filename.concat seed_dir file)))
  with
  | [] -> []
  | header :: rows ->
      let keys = String.split_on_char '\t' header in
      List.map
        (fun row ->
          let values = String.split_on_char '\t' row in
          List.mapi
            (fun index key ->
              (key, Option.value (List.nth_opt values index) ~default:""))
            keys)
        rows

let one db ?params sql =
  match Sql.query db ?params sql with
  | [ row ] -> Some (List.map snd row)
  | _ -> None

let check_player_facts db =
  let facts =
    [
      ("jamal-shead", "birthDate", Text "2002-07-24");
      ("dangelo-russell", "jerseyNumber", Null);
      ("amen-thompson", "previousTeam", Text "City Reapers (Overtime Elite)");
      ("andre-drummond", "college", Text "Connecticut");
      ("austin-reaves", "draftYear", Int 2021);
      ("bez-mbeng", "salary2025Usd", Int (3 * 73_153));
      ("blake-wesley", "salary2025Usd", Int (4_726_328 - 1_378_870 + 2_378_870));
      ("bradley-beal", "salary2025Usd", Int (19_383_010 + 5_354_000));
      ("charles-bassey", "salary2025Usd", Int ((5 * 141_463) + 113_171));
      ("jalen-green", "salary2025Usd", Int 33_333_333);
      ( "jordan-clarkson",
        "salary2025Usd",
        Int (14_285_714 - 3_634_153 + 3_634_153) );
      ("killian-hayes", "salary2025Usd", Int ((2 * 153_330) + 444_658));
      ("kyle-anderson", "salary2025Usd", Int (8_300_531 + 898_095));
      ("malachi-smith", "salary2025Usd", Int (42_650 + (2 * 73_153) + 65_838));
      ("marcus-smart", "salary2025Usd", Int (14_786_855 + 5_134_000));
      ("mason-plumlee", "salary2025Usd", Int (3_634_153 + 208_859 + 939_867));
      ("mike-conley", "salary2025Usd", Int (10_774_038 - 857_804 + 1_148_727));
      ("nick-smith-jr", "salary2025Usd", Int (2_710_680 + 649_632));
      ("damian-lillard", "salary2025Usd", Int (21_311_053 + 14_104_000));
      ( "olivier-maxence-prosper",
        "salary2025Usd",
        Int (1_002_360 + prorated 134 0 + 527_879) );
    ]
    @ List.map
        (fun (slug, days, standard) ->
          (slug, "salary2025Usd", Int (prorated days standard)))
        [
          ("aj-lawson", 172, 27_343);
          ("amari-williams", 107, 490_128);
          ("bryce-mcgowens", 122, 710_927);
          ("jd-davison", 168, 82_030);
          ("kobe-sanders", 109, 475_497);
          ("max-shulga", 145, 212_145);
          ("myron-gardner", 120, 395_029);
          ("ryan-nembhard", 130, 321_875);
          ("spencer-jones", 121, 623_967);
        ]
  in
  List.iter
    (fun (slug, field, expected) ->
      let value =
        one db ~params:[ Text slug ]
          (Printf.sprintf {|SELECT "%s" FROM Player WHERE slug = ?|} field)
      in
      validate
        (match value with Some [ value ] -> equal value expected | _ -> false)
        (Printf.sprintf "%s: %s should be %s" slug field
           (match expected with
           | Null -> "None"
           | value -> Value.to_string value)))
    facts;
  List.iter
    (fun (slug, year, team, minutes) ->
      let row =
        one db
          ~params:[ Text slug; Int year; Text team ]
          {|SELECT minutes FROM HistoricalSeasonStat JOIN Player ON Player.id = playerId
            WHERE slug = ? AND seasonYear = ? AND teamCode = ?|}
      in
      validate
        (row = Some [ Int minutes ])
        (Printf.sprintf "%s: expected %d minutes for %d %s" slug minutes year
           team))
    [
      ("aaron-nesmith", 2024, "IND", 1122);
      ("anthony-davis", 2024, "LAL", 1439);
      ("amir-coffey", 2025, "TOT", 491);
      ("collin-sexton", 2025, "TOT", 1613);
    ];
  let row =
    one db
      {|SELECT effectiveFieldGoalPct FROM HistoricalSeasonStat JOIN Player ON Player.id = playerId
        WHERE slug = 'cj-mccollum' AND seasonYear = 2024 AND teamCode = 'NOP'|}
  in
  validate
    (match row with Some [ value ] -> equal value (Float 0.530) | _ -> false)
    "cj-mccollum: expected .530 effective FG for 2024 NOP"

let check_experience db ~seed_dir =
  let prior =
    read_rows ~seed_dir "players/seasons-before-2021.tsv"
    |> List.map (fun row ->
        (List.assoc "slug" row, int_of_string (List.assoc "seasons" row)))
  in
  let errors =
    Sql.query db
      {|SELECT p.slug, p.yearsPro, COUNT(DISTINCT s.seasonYear) AS recent
        FROM Player p LEFT JOIN HistoricalSeasonStat s
          ON s.playerId = p.id AND s.games > 0 AND s.seasonYear BETWEEN 2021 AND 2025
        WHERE NOT EXISTS (SELECT 1 FROM DraftProspect WHERE playerId = p.id)
        GROUP BY p.id|}
    |> List.filter_map (fun row ->
        let slug = text row "slug" in
        let expected =
          Option.value (List.assoc_opt slug prior) ~default:0 + int row "recent"
        in
        if int_opt row "yearsPro" <> Some expected then
          Some
            (Printf.sprintf "%s: yearsPro should be %d, got %s" slug expected
               (Value.to_string (field row "yearsPro")))
        else None)
  in
  validate (errors = []) (String.concat "\n" errors)

let decimal text =
  text <> "" && String.for_all (fun c -> c >= '0' && c <= '9') text

let check_board year board actual =
  validate
    (List.length board >= 64)
    (Printf.sprintf "%d: expected at least 64 ranked prospects" year);
  let previous = ref 0 in
  let expected =
    List.mapi
      (fun index row ->
        let rank = index + 1 in
        let slug = List.assoc "slug" row in
        let published =
          Option.value (List.assoc_opt "publishedRank" row) ~default:""
        in
        validate
          (decimal published
          && int_of_string published > !previous
          && (year = 2028 || int_of_string published = rank))
          (Printf.sprintf "%d %s: invalid publishedRank '%s' at rank %d" year
             slug published rank);
        previous := int_of_string published;
        validate
          (int_of_string_opt (List.assoc "rank" row) = Some rank)
          (Printf.sprintf "%d %s: expected board rank %d" year slug rank);
        (rank, slug))
      board
  in
  validate (actual = expected)
    (Printf.sprintf "%d: ranked prospects differ from the pinned board" year)

let check_prospects db ~seed_dir =
  List.iter
    (fun year ->
      let board =
        read_rows ~seed_dir (Printf.sprintf "prospects/board-%d.tsv" year)
      in
      let rows =
        Sql.query db ~params:[ Int year ]
          {|SELECT prospect.scoutingRank, player.slug, player.birthDate
            FROM DraftProspect prospect JOIN Player player ON player.id = prospect.playerId
            WHERE prospect.draftYear = ? ORDER BY prospect.scoutingRank|}
      in
      check_board year board
        (List.map (fun row -> (int row "scoutingRank", text row "slug")) rows);
      List.iter
        (fun row ->
          match field row "birthDate" with
          | Null -> ()
          | Text birth ->
              validate (Check.valid_date birth)
                (Printf.sprintf "Invalid isoformat string: '%s'" birth);
              validate
                (int_of_string (String.sub birth 0 4) <= year - 19)
                (Printf.sprintf
                   "%s: must turn 19 by year-end to enter the %d draft"
                   (text row "slug") year)
          | _ -> validate false (text row "slug" ^ ": invalid birthDate"))
        rows)
    [ 2026; 2027; 2028 ];
  validate
    (one db
       "SELECT position, heightInches, weightLbs, previousTeam FROM Player \
        WHERE slug = 'josh-leonard'"
    = Some [ Text "SF"; Int 79; Int 205; Text "Wilson High School" ])
    "Josh Leonard's Wilson listing does not match";
  validate
    (one db
       "SELECT name, previousTeam FROM Player WHERE slug = 'tyrone-jamison-jr'"
    = Some [ Text "Tyrone Jamison Jr."; Text "Calvary Baptist Academy" ])
    "Tyrone Jamison Jr.'s signing bio does not match"

let pick_reference =
  Str.regexp {|\b\(20[0-9][0-9]\) \([A-Z][A-Z][A-Z]\) round \([12]\)\b|}

let see_directive = Str.regexp_case_fold "\\bsee\\b[ \t\n\r\011\012]*"
let see_clause = Str.regexp_case_fold {|\bsee\b[^.]*\.?|}

let all_matches regexp text =
  let rec go position acc =
    match Str.search_forward regexp text position with
    | start ->
        let stop = Str.match_end () in
        let groups =
          ( int_of_string (Str.matched_group 1 text),
            Str.matched_group 2 text,
            int_of_string (Str.matched_group 3 text) )
        in
        go (if stop > start then stop else start + 1) ((start, groups) :: acc)
    | exception Not_found -> List.rev acc
  in
  go 0 []

let describe (year, origin, round) =
  Printf.sprintf "(%d, '%s', %d)" year origin round

let check_links terms =
  let redirects = ref [] in
  List.iter
    (fun (source, note) ->
      match note with
      | None | Some "" -> ()
      | Some note ->
          let rec directives position =
            match Str.search_forward see_directive note position with
            | start ->
                let stop = Str.match_end () in
                validate
                  (Str.string_match pick_reference note stop)
                  (Printf.sprintf "%s: invalid pick reference '%s'"
                     (describe source)
                     (String.sub note start (String.length note - start)));
                directives (max stop (start + 1))
            | exception Not_found -> ()
          in
          directives 0;
          let targets =
            List.map
              (fun (_, target) ->
                let linked =
                  match List.assoc_opt target terms with
                  | Some (Some text) -> String.trim text <> ""
                  | _ -> false
                in
                validate
                  (target <> source && linked)
                  (Printf.sprintf "%s: missing linked terms on %s"
                     (describe source) (describe target));
                target)
              (all_matches pick_reference note)
          in
          if
            targets <> []
            && String.trim (Str.global_replace see_clause "" note) = ""
          then redirects := (source, targets) :: !redirects)
    terms;
  let rec follow source visited =
    validate
      (not (List.mem source visited))
      (Printf.sprintf "%s: circular pick redirect" (describe source));
    List.iter
      (fun target -> follow target (source :: visited))
      (Option.value (List.assoc_opt source !redirects) ~default:[])
  in
  List.iter (fun (source, _) -> follow source []) !redirects

let check_picks db ~seed_dir =
  let picks =
    Sql.query db
      {|SELECT pick.draftYear, pick.originalPickNumber, pick.round, original.abbreviation AS origin,
               owner.abbreviation AS owner, pick.status, pick.protectionNotes
        FROM DraftPick pick JOIN Team original ON original.id = pick.originalTeamId
        LEFT JOIN Team owner ON owner.id = pick.ownerTeamId|}
  in
  let expected =
    read_rows ~seed_dir "draft-picks/published-2026.tsv"
    |> List.map (fun row ->
        ( int_of_string (List.assoc "number" row),
          int_of_string (List.assoc "round" row),
          List.assoc "origin" row,
          Some (List.assoc "owner" row) ))
  in
  let legacy_2026 =
    List.filter
      (fun row ->
        int row "draftYear" = 2026
        && not (List.mem (text row "origin") expansion_teams))
      picks
  in
  let actual =
    List.map
      (fun row ->
        let round = int row "round" and origin = text row "origin" in
        let number = int_opt row "originalPickNumber" in
        validate
          ((round = 1 || round = 2)
          &&
          match (field row "originalPickNumber", number) with
          | Int _, Some number ->
              30 * (round - 1) < number && number <= 30 * round
          | _ -> false)
          (Printf.sprintf "2026 %s round %d: invalid published pick number %s"
             origin round
             (Value.to_string (field row "originalPickNumber")));
        let number = Option.get number in
        validate
          (text row "status" = "AVAILABLE")
          (Printf.sprintf "2026 %s pick %d: expected AVAILABLE, got %s" origin
             number (text row "status"));
        (number, round, origin, text_opt row "owner"))
      legacy_2026
  in
  validate
    (List.length expected = 60 && List.sort compare actual = expected)
    "published 2026 pick numbers, origins or owners differ";
  let expansion =
    List.filter
      (fun row ->
        int row "draftYear" = 2026
        && List.mem (text row "origin") expansion_teams)
      picks
    |> List.map (fun row ->
        ( field row "originalPickNumber",
          int row "round",
          text row "origin",
          text_opt row "owner",
          text row "status" ))
    |> List.sort_uniq compare
  in
  let wanted =
    List.concat_map
      (fun team ->
        List.map
          (fun round -> (Null, round, team, Some team, "AVAILABLE"))
          [ 1; 2 ])
      expansion_teams
    |> List.sort_uniq compare
  in
  validate (expansion = wanted)
    "expected four unnumbered, self-owned 2026 expansion picks";
  let terms =
    List.fold_left
      (fun terms row ->
        let key = (int row "draftYear", text row "origin", int row "round") in
        (key, text_opt row "protectionNotes") :: List.remove_assoc key terms)
      [] picks
    |> List.rev
  in
  check_links terms

let run db ~seed_dir =
  check_player_facts db;
  check_experience db ~seed_dir;
  check_prospects db ~seed_dir;
  check_picks db ~seed_dir
