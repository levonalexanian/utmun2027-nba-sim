open Value

exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt
let history_years = [ 2021; 2022; 2023; 2024; 2025 ]
let longest_game_minutes = 48 + (6 * 5)
let person_groups = [ "players"; "prospects"; "free-agents" ]

let valid_slug slug =
  let length = String.length slug in
  length >= 1 && length <= 80
  && String.for_all
       (fun c -> (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '-')
       slug
  && slug.[0] <> '-'
  && slug.[length - 1] <> '-'
  &&
  let rec no_double index =
    index >= length - 1
    || (not (slug.[index] = '-' && slug.[index + 1] = '-'))
       && no_double (index + 1)
  in
  no_double 0

let valid_team team =
  String.length team = 3 && String.for_all (fun c -> c >= 'A' && c <= 'Z') team

type kind = Text_column | Integer_column | Number_column

type column = {
  kind : kind;
  required : bool;
  nullable : bool;
  nonnegative : bool;
}

let fields kind ?(required = false) ?(nullable = false) names =
  List.map
    (fun name -> (name, { kind; required; nullable; nonnegative = false }))
    names

let counting_stats =
  [
    "games";
    "starts";
    "points";
    "rebounds";
    "offensiveRebounds";
    "defensiveRebounds";
    "assists";
    "steals";
    "blocks";
    "turnovers";
    "fouls";
    "fieldGoalsMade";
    "fieldGoalsAttempted";
    "threesMade";
    "threesAttempted";
    "freeThrowsMade";
    "freeThrowsAttempted";
  ]

let columns = function
  | "Player" ->
      fields Text_column ~required:true [ "slug"; "name"; "position" ]
      @ fields Text_column ~nullable:true
          [
            "secondaryPosition";
            "birthDate";
            "country";
            "college";
            "previousTeam";
            "jerseyNumber";
            "noHistoryReason";
          ]
      @ fields Integer_column ~nullable:true
          [
            "nbaPlayerId";
            "heightInches";
            "weightLbs";
            "draftYear";
            "draftPickNumber";
            "salary2025Usd";
          ]
      @ [
          ( "yearsPro",
            {
              kind = Integer_column;
              required = false;
              nullable = false;
              nonnegative = true;
            } );
        ]
  | "HistoricalSeasonStat" ->
      fields Text_column ~required:true [ "teamCode" ]
      @ fields Integer_column ~required:true
          ([ "seasonYear"; "minutes" ] @ counting_stats)
      @ fields Number_column ~nullable:true
          [
            "trueShootingPct";
            "effectiveFieldGoalPct";
            "usagePct";
            "per";
            "winShares";
            "boxPlusMinus";
            "vorp";
          ]
  | "DraftProspect" ->
      fields Integer_column ~required:true [ "draftYear"; "scoutingRank" ]
      @ fields Text_column ~nullable:true [ "scoutingNotes" ]
  | "DraftPick" ->
      fields Integer_column ~required:true [ "draftYear"; "round" ]
      @ fields Text_column ~required:true [ "originalTeam"; "status" ]
      @ fields Text_column ~required:true ~nullable:true [ "ownerTeam" ]
      @ fields Integer_column ~required:true ~nullable:true
          [ "originalPickNumber" ]
      @ fields Text_column ~nullable:true [ "protectionNotes" ]
  | table -> invalid_arg table

let group_by key rows =
  let keys =
    List.fold_left
      (fun seen row ->
        let k = key row in
        if List.mem k seen then seen else k :: seen)
      [] rows
    |> List.rev
  in
  List.map (fun k -> (k, List.filter (fun row -> key row = k) rows)) keys

let sum field rows =
  List.fold_left (fun total row -> total + int row field) 0 rows

let history_totals rows report =
  let totals =
    List.filter_map
      (fun (year, entries) ->
        let aggregates =
          List.filter (fun row -> text row "teamCode" = "TOT") entries
        in
        let splits =
          List.filter (fun row -> text row "teamCode" <> "TOT") entries
        in
        let valid =
          if List.length splits = 1 then aggregates = []
          else List.length splits > 1 && List.length aggregates = 1
        in
        let in_window = List.mem year history_years in
        report in_window
          (Printf.sprintf "%d is outside the 2021–25 history window" year);
        report valid
          (Printf.sprintf
             "%d needs one team row, or all team splits and a TOT row" year);
        if not (in_window && valid) then None
        else
          let total =
            match aggregates with total :: _ -> total | [] -> List.hd splits
          in
          List.iter
            (fun row ->
              let team = text row "teamCode" in
              let games = int row "games" in
              report
                (team = "TOT" || games <= 82)
                (Printf.sprintf "%d %s exceeds 82 games" year team);
              report
                (int row "minutes" <= longest_game_minutes * games)
                (Printf.sprintf
                   "%d %s minutes exceed even six overtimes per appearance" year
                   team);
              let fga = float row "fieldGoalsAttempted" in
              let ts_attempts =
                fga +. (0.44 *. float row "freeThrowsAttempted")
              in
              let ts =
                if ts_attempts <> 0. then
                  Some (float row "points" /. (2. *. ts_attempts))
                else None
              in
              let efg =
                if fga <> 0. then
                  Some
                    ((float row "fieldGoalsMade"
                     +. (0.5 *. float row "threesMade"))
                    /. fga)
                else None
              in
              let close stored computed =
                match (field row stored, computed) with
                | Null, _ -> true
                | _, Some value ->
                    Float.abs (float row stored -. value) <= 0.00050001
                | _, None -> false
              in
              report
                (close "trueShootingPct" ts)
                (Printf.sprintf
                   "%d %s trueShootingPct disagrees with PTS, FGA and FTA" year
                   team);
              report
                (close "effectiveFieldGoalPct" efg)
                (Printf.sprintf
                   "%d %s effectiveFieldGoalPct disagrees with FGM, 3PM and FGA"
                   year team))
            entries;
          if aggregates <> [] then begin
            List.iter
              (fun field ->
                report
                  (int total field = sum field splits)
                  (Printf.sprintf "%d TOT %s differs from the team splits" year
                     field))
              counting_stats;
            report
              (abs (int total "minutes" - sum "minutes" splits)
              <= List.length splits / 2)
              (Printf.sprintf
                 "%d TOT minutes differ from the team splits beyond rounding"
                 year)
          end;
          Some total)
      (group_by (fun row -> int row "seasonYear") rows)
  in
  List.stable_sort
    (fun a b -> compare (int a "seasonYear") (int b "seasonYear"))
    totals

let same_history actual expected =
  List.length actual = List.length expected
  && List.for_all
       (fun row ->
         List.exists
           (fun found ->
             equal (field found "seasonYear") (field row "seasonYear")
             && equal (field found "teamCode") (field row "teamCode")
             && same_facts found row)
           actual)
       expected

type assignment = { team : string; rotation_order : int; is_starter : int }

let opening_rosters seed_dir =
  let file = Filename.concat seed_dir "opening-rosters.tsv" in
  let text = Text.read_utf8 file in
  let text =
    if String.ends_with ~suffix:"\r\n" text then
      String.sub text 0 (String.length text - 2)
    else if String.ends_with ~suffix:"\n" text then
      String.sub text 0 (String.length text - 1)
    else text
  in
  match Text.lines text with
  | [] -> fail "Invalid opening-rosters.tsv header"
  | header :: lines ->
      if header <> "team\tslug\trotationOrder" then
        fail "Invalid opening-rosters.tsv header";
      let expected = Hashtbl.create 512 in
      let order = ref [] in
      let rotations = Hashtbl.create 32 in
      List.iter
        (fun line ->
          match String.split_on_char '\t' line with
          | [ team; slug; rotation ]
            when valid_team team && valid_slug slug
                 && (not (Hashtbl.mem expected slug))
                 && List.mem rotation
                      (List.init 15 (fun index -> string_of_int (index + 1))) ->
              let rotation_order = int_of_string rotation in
              let orders =
                match Hashtbl.find_opt rotations team with
                | Some orders -> orders
                | None ->
                    let orders = Hashtbl.create 16 in
                    Hashtbl.replace rotations team orders;
                    orders
              in
              if Hashtbl.mem orders rotation_order then
                fail "opening-rosters.tsv: duplicate rotation %s #%d" team
                  rotation_order;
              Hashtbl.replace orders rotation_order ();
              Hashtbl.replace expected slug
                {
                  team;
                  rotation_order;
                  is_starter = (if rotation_order <= 5 then 1 else 0);
                };
              order := slug :: !order
          | _ ->
              fail "opening-rosters.tsv: invalid or duplicate assignment: %s"
                line)
        lines;
      if
        Hashtbl.length expected <> 450
        || Hashtbl.length rotations <> 30
        || Hashtbl.fold
             (fun _ orders bad -> bad || Hashtbl.length orders <> 15)
             rotations false
      then
        fail
          "opening-rosters.tsv must give each of 30 teams 15 unique players \
           and slots";
      List.rev_map (fun slug -> (slug, Hashtbl.find expected slug)) !order

type token = { text : string; start : int; stop : int }

let read_literal_inserts ~directory file allowed =
  let input = Text.read_utf8 (Filename.concat directory file) in
  let length = String.length input in
  let cursor = ref 0 in
  let found : token option ref = ref None in
  let line_of offset =
    let count = ref 1 in
    for index = 0 to min offset length - 1 do
      if input.[index] = '\n' then incr count
    done;
    !count
  in
  let error ?(offset = !cursor) message =
    fail "%s:%d: %s" file (line_of offset) message
  in
  let is_digit c = c >= '0' && c <= '9' in
  let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') in
  let is_alnum c = is_alpha c || is_digit c in
  let skip_gap () =
    let rec go () =
      if !cursor < length then
        let c = input.[!cursor] in
        if String.contains " \t\n\r\011\012" c then (
          incr cursor;
          go ())
        else if c = '-' && !cursor + 1 < length && input.[!cursor + 1] = '-'
        then begin
          while !cursor < length && input.[!cursor] <> '\n' do
            incr cursor
          done;
          go ()
        end
        else if c = '/' && !cursor + 1 < length && input.[!cursor + 1] = '*'
        then
          match String.index_from_opt input (!cursor + 2) '*' with
          | _ -> (
              let rec close index =
                if index + 1 >= length then None
                else if input.[index] = '*' && input.[index + 1] = '/' then
                  Some (index + 2)
                else close (index + 1)
              in
              match close (!cursor + 2) with
              | Some stop ->
                  cursor := stop;
                  go ()
              | None -> ())
    in
    go ()
  in
  let scan_number start =
    let index = ref start in
    if !index < length && (input.[!index] = '+' || input.[!index] = '-') then
      incr index;
    let digits_from i =
      let j = ref i in
      while !j < length && is_digit input.[!j] do
        incr j
      done;
      !j
    in
    let after_int = digits_from !index in
    let mantissa_end =
      if after_int > !index then
        if after_int < length && input.[after_int] = '.' then
          digits_from (after_int + 1)
        else after_int
      else if !index < length && input.[!index] = '.' then
        let frac = digits_from (!index + 1) in
        if frac > !index + 1 then frac else -1
      else -1
    in
    if mantissa_end < 0 then None
    else
      let stop =
        if
          mantissa_end < length
          && (input.[mantissa_end] = 'e' || input.[mantissa_end] = 'E')
        then (
          let exp = ref (mantissa_end + 1) in
          if !exp < length && (input.[!exp] = '+' || input.[!exp] = '-') then
            incr exp;
          let digits = digits_from !exp in
          if digits > !exp then digits else mantissa_end)
        else mantissa_end
      in
      Some stop
  in
  let scan start =
    if start >= length then None
    else
      let c = input.[start] in
      if c = '\'' then
        let rec close index =
          if index >= length then None
          else if input.[index] = '\'' then
            if index + 1 < length && input.[index + 1] = '\'' then
              close (index + 2)
            else Some (index + 1)
          else close (index + 1)
        in
        close (start + 1)
      else if c = '"' && start + 1 < length && is_alpha input.[start + 1] then (
        let index = ref (start + 2) in
        while !index < length && is_alnum input.[!index] do
          incr index
        done;
        if !index < length && input.[!index] = '"' then Some (!index + 1)
        else None)
      else
        match scan_number start with
        | Some stop -> Some stop
        | None ->
            if is_alpha c then begin
              let index = ref (start + 1) in
              while !index < length && is_alnum input.[!index] do
                incr index
              done;
              Some !index
            end
            else if String.contains "(),;" c then Some (start + 1)
            else None
  in
  let advance () =
    skip_gap ();
    match scan !cursor with
    | Some stop ->
        found :=
          Some
            {
              text = String.sub input !cursor (stop - !cursor);
              start = !cursor;
              stop;
            }
    | None ->
        found := None;
        if !cursor < length then
          error "expected a SQL keyword, identifier, or literal"
  in
  let current () = Option.map (fun token -> token.text) !found in
  let take () =
    match !found with
    | Some token ->
        cursor := token.stop;
        advance ();
        token.text
    | None -> error "unexpected end of file"
  in
  let expect value =
    match current () with
    | Some text when String.uppercase_ascii text = value -> ignore (take ())
    | other ->
        error
          (Printf.sprintf "expected %s, got %s" value
             (Option.value other ~default:"end of file"))
  in
  let identifier () =
    match current () with
    | Some text
      when (String.length text >= 3 && text.[0] = '"' && is_alpha text.[1])
           || (text <> "" && is_alpha text.[0] && String.for_all is_alnum text)
      ->
        String.concat "" (String.split_on_char '"' (take ()))
    | _ -> error "expected an identifier"
  in
  let safe = 9007199254740991 in
  let value () =
    match current () with
    | Some text when text.[0] = '\'' ->
        ignore (take ());
        let inner = String.sub text 1 (String.length text - 2) in
        (Text (Str.global_replace (Str.regexp_string "''") "'" inner), text)
    | Some text when String.uppercase_ascii text = "NULL" ->
        ignore (take ());
        (Null, text)
    | Some text when String.contains "+-.0123456789" text.[0] -> (
        let integral =
          let body =
            if text.[0] = '+' || text.[0] = '-' then
              String.sub text 1 (String.length text - 1)
            else text
          in
          body <> "" && String.for_all is_digit body
        in
        let number = float_of_string_opt text in
        match number with
        | Some number when Float.is_finite number ->
            if Float.is_integer number then
              if Float.abs number <= Float.of_int safe then (
                ignore (take ());
                if integral then (Int (Float.to_int number), text)
                else (Float number, text))
              else error "expected a quoted string, safe number, or NULL"
            else (
              ignore (take ());
              (Float number, text))
        | _ -> error "expected a quoted string, safe number, or NULL")
    | _ -> error "expected a quoted string, safe number, or NULL"
  in
  let list element =
    expect "(";
    let first = element () in
    let rec more acc =
      if current () = Some "," then (
        ignore (take ());
        more (element () :: acc))
      else List.rev acc
    in
    let entries = more [ first ] in
    expect ")";
    entries
  in
  advance ();
  let tables = Hashtbl.create 4 in
  List.iter (fun table -> Hashtbl.replace tables table []) allowed;
  while Option.is_some !found do
    expect "INSERT";
    expect "INTO";
    let table = identifier () in
    if not (Hashtbl.mem tables table) then
      error (table ^ " inserts are outside this file's scope");
    let keys = list identifier in
    let definitions = columns table in
    let required =
      List.filter_map
        (fun (name, column) -> if column.required then Some name else None)
        definitions
    in
    if
      List.length (List.sort_uniq String.compare keys) <> List.length keys
      || List.exists (fun key -> not (List.mem_assoc key definitions)) keys
    then
      error
        (Printf.sprintf "%s has duplicate or unsupported columns: %s" table
           (String.concat ", " keys));
    if List.exists (fun key -> not (List.mem key keys)) required then
      error
        (Printf.sprintf "%s requires %s" table (String.concat ", " required));
    expect "VALUES";
    let rec rows () =
      let values =
        list (fun () ->
            let offset = !cursor in
            let literal, raw = value () in
            (offset, raw, literal))
      in
      if List.length values <> List.length keys then
        error
          (Printf.sprintf "%s has a different number of columns and values"
             table);
      let row = ref (List.map (fun (name, _) -> (name, Null)) definitions) in
      List.iter2
        (fun key (offset, raw, literal) ->
          let column = List.assoc key definitions in
          let integral_raw =
            let body =
              if raw <> "" && (raw.[0] = '+' || raw.[0] = '-') then
                String.sub raw 1 (String.length raw - 1)
              else raw
            in
            body <> "" && String.for_all is_digit body
          in
          let valid =
            match literal with
            | Null -> column.nullable
            | Text _ -> column.kind = Text_column
            | Int _ ->
                column.kind = Integer_column || column.kind = Number_column
            | Float number ->
                column.kind = Integer_column
                && integral_raw && Float.is_integer number
                || column.kind = Number_column
          in
          let below_min =
            column.nonnegative
            &&
            match literal with
            | Int n -> n < 0
            | Float n -> n < 0.
            | _ -> false
          in
          if (not valid) || below_min then begin
            let expected =
              if column.nonnegative then "a nonnegative integer"
              else
                match column.kind with
                | Text_column -> "a quoted string"
                | Integer_column -> "an integer"
                | Number_column -> "a number"
            in
            error ~offset
              (Printf.sprintf "%s.%s requires %s%s" table key expected
                 (if column.nullable then " or NULL" else ""))
          end;
          row :=
            List.map
              (fun (name, existing) ->
                if name = key then (name, literal) else (name, existing))
              !row)
        keys values;
      Hashtbl.replace tables table (Hashtbl.find tables table @ [ !row ]);
      if current () = Some "," then (
        ignore (take ());
        rows ())
    in
    rows ();
    expect ";"
  done;
  tables

let files_in seed_dir group =
  let directory = Filename.concat seed_dir group in
  if not (Sys.file_exists directory) then []
  else
    Sys.readdir directory |> Array.to_list
    |> List.filter (fun name ->
        Filename.check_suffix name ".sql"
        && not (Sys.is_directory (Filename.concat directory name)))
    |> List.sort String.compare

let set_in_place row key value =
  List.map
    (fun (name, existing) ->
      if name = key then (name, value) else (name, existing))
    row

type person = {
  file : string;
  slug : string;
  group : string;
  player : row;
  stats : row list;
  totals : row list;
  prospect : row option;
}

type pick_file = { pick_file : string; original : string; assets : row list }
type inputs = { people : person list; picks : pick_file list }

let read_person ~seed_dir group name slug legacy_teams =
  let file = Filename.concat group name in
  let allowed =
    [ "Player"; "HistoricalSeasonStat" ]
    @ if group = "prospects" then [ "DraftProspect" ] else []
  in
  let tables = read_literal_inserts ~directory:seed_dir file allowed in
  let players = Hashtbl.find tables "Player" in
  let player =
    match players with
    | [ player ] when text player "slug" = slug -> player
    | _ -> fail "%s: expected exactly one Player row with slug '%s'" file slug
  in
  if String.trim (text player "name") = "" then
    fail "%s: player name must not be blank" file;
  let prospects = Hashtbl.find_opt tables "DraftProspect" in
  let player = ref player in
  (match prospects with
  | Some [ prospect ] -> (
      if field !player "draftPickNumber" <> Null then
        fail "%s: Player.draftPickNumber must be NULL for prospects" file;
      let draft_year = int prospect "draftYear" in
      if field !player "draftYear" = Null then
        player := set_in_place !player "draftYear" (Int draft_year);
      if int_opt !player "draftYear" <> Some draft_year then
        fail "%s: Player.draftYear differs from prospect class" file;
      match text_opt !player "birthDate" with
      | Some birth when birth <> "" ->
          let year =
            int_of_string_opt (String.sub birth 0 (min 4 (String.length birth)))
          in
          if
            match year with
            | Some year -> year > draft_year - 19
            | None -> false
          then
            fail "%s: prospect must turn 19 by the end of the draft year" file
      | _ -> ())
  | Some _ -> fail "%s: expected exactly one DraftProspect row" file
  | None -> ());
  let stats = Hashtbl.find tables "HistoricalSeasonStat" in
  let keys =
    List.sort_uniq compare
      (List.map (fun row -> (int row "seasonYear", text row "teamCode")) stats)
  in
  if List.length keys <> List.length stats then
    fail "%s: duplicate historical season/team rows" file;
  List.iter
    (fun row ->
      let team = text row "teamCode" in
      if team <> "TOT" && not (List.mem team legacy_teams) then
        fail "%s: invalid historical team %s" file team)
    stats;
  let totals =
    history_totals stats (fun valid message ->
        if not valid then fail "%s: %s" file message)
  in
  let draft_year = int_opt !player "draftYear" in
  let years_pro = int_opt !player "yearsPro" in
  (match (draft_year, totals) with
  | Some year, first :: _ when year > int first "seasonYear" ->
      fail "%s: draft year follows first NBA season" file
  | _ -> ());
  (match years_pro with
  | Some years when years < List.length totals ->
      fail "%s: yearsPro below seasons with appearances" file
  | _ -> ());
  (match (draft_year, years_pro) with
  | Some year, Some years
    when years > List.length totals + max 0 (List.hd history_years - year) ->
      fail "%s: yearsPro exceeds possible seasons with appearances" file
  | _ -> ());
  if field !player "yearsPro" = Null then
    player := set_in_place !player "yearsPro" (Int 0);
  let prospect =
    match prospects with Some [ prospect ] -> Some prospect | _ -> None
  in
  { file; slug; group; player = !player; stats; totals; prospect }

let seed_inputs ~seed_dir rosters legacy_teams expansion_teams team =
  let seen = Hashtbl.create 1024 in
  let people =
    List.concat_map
      (fun group ->
        List.filter_map
          (fun name ->
            let slug = Filename.chop_suffix name ".sql" in
            let assignment = List.assoc_opt slug rosters in
            let skip =
              match team with
              | Some team ->
                  group <> "players"
                  || Option.map (fun a -> a.team) assignment <> Some team
              | None -> false
            in
            if skip then None
            else begin
              if (not (valid_slug slug)) || Hashtbl.mem seen slug then
                fail "%s/%s: invalid or duplicate player slug" group name;
              if Option.is_some assignment <> (group = "players") then
                fail "%s/%s: group does not match opening-rosters.tsv" group
                  name;
              Hashtbl.replace seen slug ();
              Some (read_person ~seed_dir group name slug legacy_teams)
            end)
          (files_in seed_dir group))
      person_groups
  in
  let picks =
    List.filter_map
      (fun name ->
        let original = Filename.chop_suffix name ".sql" in
        if match team with Some team -> original <> team | None -> false then
          None
        else begin
          let file = Filename.concat "draft-picks" name in
          let expansion = List.mem original expansion_teams in
          if (not expansion) && not (List.mem original legacy_teams) then
            fail "%s: unknown original team" file;
          let assets =
            Hashtbl.find
              (read_literal_inserts ~directory:seed_dir file [ "DraftPick" ])
              "DraftPick"
          in
          if assets = [] then fail "%s: no draft picks" file;
          let keys = Hashtbl.create 16 in
          List.iter
            (fun asset ->
              let draft_year = int_opt asset "draftYear" in
              let round = int asset "round" in
              let owner = text_opt asset "ownerTeam" in
              let status = text asset "status" in
              if text asset "originalTeam" <> original then
                fail "%s: originalTeam must be '%s'" file original;
              (match draft_year with
              | Some year
                when year >= 2026 && year <= 2031 && (round = 1 || round = 2) ->
                  ()
              | _ ->
                  fail "%s: expected a 2026–2031 first or second round pick"
                    file);
              let draft_year = Option.get draft_year in
              if
                not (List.mem status [ "AVAILABLE"; "UNRESOLVED"; "FORFEITED" ])
              then fail "%s: invalid opening status %s" file status;
              (match owner with
              | Some owner
                when not
                       (List.mem owner legacy_teams
                       || List.mem owner expansion_teams) ->
                  fail "%s: unknown owning team %s" file owner
              | _ -> ());
              if status = "FORFEITED" && owner <> None then
                fail "%s: opening forfeitures cannot have owners" file;
              if expansion && (owner <> Some original || status <> "AVAILABLE")
              then
                fail "%s: expansion picks must open available and self-owned"
                  file;
              if draft_year = 2026 && not expansion then
                match field asset "originalPickNumber" with
                | Int number
                  when number >= 1 + (30 * (round - 1)) && number <= 30 * round
                  ->
                    ()
                | _ ->
                    fail "%s: invalid published 2026 round %d pick number" file
                      round
              else if field asset "originalPickNumber" <> Null then
                fail "%s: only legacy teams get published 2026 pick numbers"
                  file;
              let key = (draft_year, round) in
              if Hashtbl.mem keys key then
                fail "%s: duplicate draft pick %d/%d" file draft_year round;
              Hashtbl.replace keys key ())
            assets;
          Some { pick_file = file; original; assets }
        end)
      (files_in seed_dir "draft-picks")
  in
  { people; picks }
