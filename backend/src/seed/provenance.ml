let pools = [ "players"; "free-agents"; "prospects"; "draft-picks" ]

let season_rosters =
  [
    ( "https://www.nba.com/gamenotes/bulls.pdf?tid=1732254249398",
      "https://www.basketball-reference.com/teams/CHI/2026.html" );
    ( "https://www.nba.com/gamenotes/wizards.pdf",
      "https://www.basketball-reference.com/teams/WAS/2026.html" );
  ]

let shared =
  [
    ( "draft-rank/2026",
      [
        "https://www.rookiescale.com/2026-consensus-board/";
        "https://github.com/levonalexanian/utmun2027-nba-sim/pull/9";
      ] );
    ("draft-rank/2027", [ "https://spreadsheetsports.com/draft/2027/" ]);
    ( "draft-rank/2028",
      [
        "https://ultimatebigboard.com/nba/2028/";
        "https://www.ultimatenba.com/en/draft/prospects/2028/";
      ] );
    ( "published-picks/2026",
      [ "https://pr.nba.com/2026-nba-draft-lottery-results/" ] );
  ]

let review_key line =
  if not (String.starts_with ~prefix:"| " line) then None
  else
    let rest = String.sub line 2 (String.length line - 2) in
    match String.index_opt rest '|' with
    | None -> None
    | Some bar ->
        let key = String.sub rest 0 bar in
        let after = String.sub rest bar (String.length rest - bar) in
        let contains needle text =
          let n = String.length needle and t = String.length text in
          let rec go i =
            i + n <= t && (String.sub text i n = needle || go (i + 1))
          in
          go 0
        in
        if
          bar >= 2
          && key.[bar - 1] = ' '
          && String.starts_with ~prefix:"| " after
          && (contains "http:" after || contains "https:" after)
          && not (String.contains key '\r')
        then Some (String.sub key 0 (bar - 1))
        else None

let player_slug key =
  Text.slugify
    ~drop:(fun u ->
      Text.is_mark u
      || Uchar.to_int u = Char.code '.'
      || Uchar.to_int u = 0x2019
      || Uchar.to_int u = Char.code '\'')
    (Text.nfkd key)

let review_sources seed_dir pool =
  let path = Filename.concat (Filename.concat seed_dir pool) "SOURCES.md" in
  let entries = Hashtbl.create 64 in
  if Sys.file_exists path then begin
    let board =
      if pool = "prospects" then
        Some
          (Text.tsv_rows
             (Text.read_utf8
                (Filename.concat
                   (Filename.concat seed_dir pool)
                   "board-2026.tsv"))
          |> List.filter_map (function
            | rank :: slug :: _ -> Some (rank, slug)
            | _ -> None))
      else None
    in
    List.iter
      (fun line ->
        match review_key line with
        | None -> ()
        | Some key ->
            let slug = if pool = "players" then player_slug key else key in
            List.iter
              (fun origin ->
                let name =
                  match Option.bind board (List.assoc_opt origin) with
                  | Some slug -> slug
                  | None -> origin
                in
                let file = pool ^ "/" ^ name ^ ".sql" in
                let previous =
                  Option.value (Hashtbl.find_opt entries file) ~default:""
                in
                Hashtbl.replace entries file (previous ^ "\n" ^ line))
              (String.split_on_char '/' slug))
      (String.split_on_char '\n' (Text.read_utf8 path))
  end;
  entries

let extract_urls text =
  let excluded u =
    Text.js_space u
    || List.mem (Uchar.to_int u)
         (List.map Char.code [ '\''; '"'; '<'; '>'; '|' ])
  in
  List.map (Text.span_text text) (Text.url_spans ~excluded text)

let clean url =
  let rec strip url =
    if url <> "" && String.contains ",.;" url.[String.length url - 1] then
      strip (String.sub url 0 (String.length url - 1))
    else url
  in
  let url = strip url in
  let count c =
    String.fold_left (fun n x -> if x = c then n + 1 else n) 0 url
  in
  let rec balance url remaining =
    if remaining > 0 && String.ends_with ~suffix:")" url then
      balance (String.sub url 0 (String.length url - 1)) (remaining - 1)
    else url
  in
  let url = balance url (count ')' - count '(') in
  Option.value (List.assoc_opt url season_rosters) ~default:url

let cited_sources seed_dir =
  let reviews = Hashtbl.create 4 in
  fun file ->
    let pool = List.hd (String.split_on_char '/' file) in
    if not (Hashtbl.mem reviews pool) then
      Hashtbl.replace reviews pool (review_sources seed_dir pool);
    let notes = Hashtbl.find_opt (Hashtbl.find reviews pool) file in
    let sql =
      if pool = "free-agents" then ""
      else Text.read_utf8 (Filename.concat seed_dir file)
    in
    let urls =
      extract_urls (sql ^ "\n" ^ Option.value notes ~default:"")
      |> List.map clean
      |> List.sort_uniq String.compare
    in
    (urls, notes)

let sources_tsv seed_dir =
  let sources = cited_sources seed_dir in
  let rows =
    shared
    @ List.concat_map
        (fun pool ->
          Sys.readdir (Filename.concat seed_dir pool)
          |> Array.to_list
          |> List.filter (fun name -> Filename.check_suffix name ".sql")
          |> List.sort String.compare
          |> List.filter_map (fun name ->
              let relative = pool ^ "/" ^ name in
              let urls, _ = sources relative in
              if urls <> [] || pool <> "draft-picks" then Some (relative, urls)
              else None))
        pools
  in
  "seed\tsourceURLs\n"
  ^ String.concat ""
      (List.map
         (fun (key, urls) -> key ^ "\t" ^ String.concat " " urls ^ "\n")
         rows)

let check ~seed_dir (people : Inputs.person list)
    (picks : Inputs.pick_file list) report mode =
  let text = Text.read_utf8 (Filename.concat seed_dir "sources.tsv") in
  let lines = Text.lines (Text.trim_end text) in
  let header, rows =
    match lines with header :: rows -> (header, rows) | [] -> ("", [])
  in
  let sources = cited_sources seed_dir in
  let records = Hashtbl.create 1024 in
  let order = ref [] in
  report (header = "seed\tsourceURLs") "Invalid sources.tsv header";
  List.iter
    (fun row ->
      let key, urls, extra =
        match String.split_on_char '\t' row with
        | [ key ] -> (key, [], false)
        | [ key; list ] -> (key, String.split_on_char ' ' list, false)
        | key :: list :: _ -> (key, String.split_on_char ' ' list, true)
        | [] -> ("", [], false)
      in
      let valid = urls <> [] && List.for_all Text.url_like urls in
      report
        ((not (Hashtbl.mem records key)) && (not extra) && valid)
        (Printf.sprintf "sources.tsv: invalid or duplicate source entry for %s"
           key);
      if not (Hashtbl.mem records key) then order := key :: !order;
      Hashtbl.replace records key urls)
    rows;
  let required = ref [] in
  let require key =
    if not (List.mem key !required) then required := !required @ [ key ]
  in
  let compare key urls =
    report
      (Hashtbl.find_opt records key = Some urls)
      (Printf.sprintf "sources.tsv: missing or outdated sources for %s" key);
    Hashtbl.remove records key
  in
  List.iter
    (fun (person : Inputs.person) ->
      let urls, notes = sources person.file in
      report (urls <> [])
        (Printf.sprintf "Missing citations for %s" person.file);
      compare person.file urls;
      Option.iter
        (fun prospect ->
          let year = Value.int prospect "draftYear" in
          if year = 2026 || year = 2028 then
            report (Option.is_some notes)
              (Printf.sprintf "prospects/SOURCES.md: missing review for %s"
                 person.file);
          require (Printf.sprintf "draft-rank/%d" year))
        person.prospect)
    people;
  List.iter
    (fun ({ pick_file; assets; _ } : Inputs.pick_file) ->
      let urls, _ = sources pick_file in
      if urls <> [] then compare pick_file urls
      else
        report
          (not (Hashtbl.mem records pick_file))
          (Printf.sprintf "sources.tsv: stale sources for %s" pick_file);
      List.iter
        (fun asset ->
          if Value.field asset "originalPickNumber" <> Value.Null then
            require
              (Printf.sprintf "published-picks/%d"
                 (Value.int asset "draftYear")))
        assets)
    picks;
  List.iter
    (fun (key, urls) ->
      if mode = `Full || List.mem key !required then compare key urls;
      required := List.filter (( <> ) key) !required)
    shared;
  List.iter
    (fun key ->
      report false (Printf.sprintf "Missing shared reference for %s" key))
    !required;
  if mode = `Full then
    List.iter
      (fun key ->
        if Hashtbl.mem records key then
          report false (Printf.sprintf "sources.tsv: orphaned entry for %s" key))
      (List.rev !order)
