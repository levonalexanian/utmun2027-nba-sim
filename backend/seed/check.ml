open Value

let minimum_prospects = 64
let minimum_free_agents = 32

let check_league db (opening : League.opening) expansion_teams legacy_teams
    report =
  let teams = Sql.query db {|SELECT * FROM "Team" ORDER BY "abbreviation"|} in
  let settings =
    Sql.query_one db
      ~params:[ field opening.settings "id" ]
      {|SELECT * FROM "LeagueSettings" WHERE "id" = ?|}
  in
  let seasons =
    Sql.query db {|SELECT * FROM "SimSeason" ORDER BY "startYear"|}
  in
  let current_year = int opening.settings "currentYear" in
  let opening_season =
    List.find_opt (fun row -> int row "startYear" = current_year) seasons
  in
  let classes =
    Sql.query db {|SELECT "draftYear" FROM "DraftClass" ORDER BY "draftYear"|}
  in
  let by_team abbreviation =
    List.find_opt (fun row -> text row "abbreviation" = abbreviation) teams
  in
  let expansion =
    List.filter (fun row -> truthy (field row "isExpansion")) teams
    |> List.map (fun row -> text row "abbreviation")
  in
  report
    (List.length teams = 32
    && List.length
         (List.filter (fun row -> text row "conference" = "EAST") teams)
       = 16)
    "Expected 32 teams with 16 in each conference";
  List.iter
    (fun expected ->
      let abbreviation = text expected "abbreviation" in
      report
        (match by_team abbreviation with
        | Some row -> same_facts row expected
        | None -> false)
        (abbreviation ^ ": team identity differs from opening fixture"))
    opening.teams;
  report
    (expansion = List.sort String.compare expansion_teams)
    "Expected only LVJ and SEA as expansion teams";
  let placed abbreviation conference division =
    match by_team abbreviation with
    | Some row ->
        text row "conference" = conference && text row "division" = division
    | None -> false
  in
  report (placed "MIN" "EAST" "CENTRAL") "Expected MIN in East/Central";
  report
    (placed "SEA" "WEST" "NORTHWEST" && placed "LVJ" "WEST" "PACIFIC")
    "Expected SEA in West/Northwest and LVJ in West/Pacific";
  List.iter
    (fun team ->
      report
        (match by_team team with
        | Some row -> not (truthy (field row "isExpansion"))
        | None -> false)
        ("Missing legacy team " ^ team))
    legacy_teams;
  let expected_settings = List.remove_assoc "currentYear" opening.settings in
  report
    (match (settings, opening_season) with
    | Some settings, Some season ->
        equal (field settings "currentSeasonId") (field season "id")
        && same_facts settings expected_settings
    | _ -> false)
    (Printf.sprintf "Expected opening league settings and current season %d"
       current_year);
  report
    (List.length seasons = List.length opening.seasons
    && List.for_all2
         (fun season expected ->
           same_facts season expected
           && int season "regularSeasonDay" = 0
           && int season "tradeDeadlinePassed" = 0
           && int season "lotteryRevealedCount" = 0
           && field season "lotterySeed" = Null)
         (List.filteri
            (fun index _ -> index < List.length opening.seasons)
            seasons)
         (List.filteri
            (fun index _ -> index < List.length seasons)
            opening.seasons))
    "Expected the three opening seasons with configured seeds, salary rules \
     and initial phase state";
  let draft_years = List.map (fun row -> int row "startYear") opening.seasons in
  report
    (List.map (fun row -> int row "draftYear") classes = draft_years)
    "Expected the 2026, 2027 and 2028 draft classes";
  report
    (not
       (Sql.exists db
          {|SELECT 1 FROM "SimSeason" s CROSS JOIN "Team" t
            LEFT JOIN "SeasonTeam" st ON st."seasonId" = s."id" AND st."teamId" = t."id"
            WHERE st."teamId" IS NULL OR st."conferenceSeed" IS NOT NULL OR st."playoffSeed" IS NOT NULL
              OR st."lotteryOrder" IS NOT NULL OR st."lotteryWeight" IS NOT NULL
            LIMIT 1|}))
    "Expected every opening season/team assignment with no standings or \
     lottery fields";
  let drafts = Sql.query db {|SELECT * FROM "ExpansionDraft"|} in
  report
    (match (drafts, opening_season) with
    | [ draft ], Some season ->
        equal (field draft "seasonId") (field season "id")
        && field draft "firstTeamId" = Null
        && field draft "protectionsLockedAt" = Null
        && field draft "completedAt" = Null
    | _ -> false)
    "Expected a new unlocked 2026 expansion draft";
  report
    (not
       (Sql.exists db
          {|SELECT 1 FROM "ExpansionProtection" UNION ALL SELECT 1 FROM "ExpansionPick" LIMIT 1|}))
    "Expected no opening expansion protections or picks";
  report
    (not
       (Sql.exists db
          {|SELECT 1 FROM "Team" t LEFT JOIN "TeamTactics" tt ON tt."teamId" = t."id"
            WHERE tt."teamId" IS NULL OR tt."pace" <> 0 OR tt."threePointEmphasis" <> 0
              OR tt."defensiveFocus" <> 'BALANCED' OR tt."loadManagement" <> 0
              OR tt."developmentPlan" <> 'BALANCED' OR tt."notes" IS NOT NULL
            LIMIT 1|}))
    "Expected default opening tactics for every team";
  report
    (not
       (Sql.exists db
          {|WITH roles("role") AS (VALUES ('HEAD_COACH'), ('DEVELOPMENT'), ('NUTRITION'))
            SELECT 1 FROM "Team" t CROSS JOIN roles r
            LEFT JOIN "TeamStaff" ts ON ts."teamId" = t."id" AND ts."role" = r."role"
            WHERE ts."teamId" IS NULL OR ts."quality" <> 5 OR ts."name" IS NOT NULL OR ts."plan" IS NOT NULL
            LIMIT 1|}))
    "Expected three default opening staff roles for every team";
  report
    (not
       (Sql.exists db
          {|SELECT 1 FROM "Team" t WHERE t."isExpansion" AND (
              EXISTS (SELECT 1 FROM "OpeningRosterSpot" o WHERE o."teamId" = t."id")
              OR EXISTS (SELECT 1 FROM "RosterSpot" r WHERE r."teamId" = t."id")
            )|}))
    "Expected empty opening rosters for SEA and LVJ";
  opening_season

let valid_date value =
  String.length value = 10
  && value.[4] = '-'
  && value.[7] = '-'
  && String.for_all
       (fun c -> c >= '0' && c <= '9')
       (String.sub value 0 4 ^ String.sub value 5 2 ^ String.sub value 8 2)
  &&
  let year = int_of_string (String.sub value 0 4)
  and month = int_of_string (String.sub value 5 2)
  and day = int_of_string (String.sub value 8 2) in
  let leap = (year mod 4 = 0 && year mod 100 <> 0) || year mod 400 = 0 in
  let days =
    match month with
    | 2 -> if leap then 29 else 28
    | 4 | 6 | 9 | 11 -> 30
    | _ -> 31
  in
  month >= 1 && month <= 12 && day >= 1 && day <= days

let sourced_reason reason =
  let spans = Text.url_spans ~excluded:Text.js_space reason in
  let rest, last =
    List.fold_left
      (fun (parts, position) (start, stop) ->
        (String.sub reason position (start - position) :: parts, stop))
      ([], 0) spans
  in
  let remainder =
    String.concat ""
      (List.rev (String.sub reason last (String.length reason - last) :: rest))
  in
  List.exists (fun span -> Text.url_like (Text.span_text reason span)) spans
  && Text.has_letter remainder

let check_people db (people : Inputs.person list) rosters opening_season team
    draft_years report =
  let manifest_slugs =
    match team with
    | Some team ->
        List.filter_map
          (fun (slug, (a : Inputs.assignment)) ->
            if a.team = team then Some slug else None)
          rosters
    | None -> []
  in
  let filter, filter_params =
    match team with
    | Some team ->
        ( Printf.sprintf
            {|WHERE opening."abbreviation" = ? OR live."abbreviation" = ? %s|}
            (if manifest_slugs = [] then ""
             else
               Printf.sprintf {|OR p."slug" IN (%s)|}
                 (String.concat ", " (List.map (fun _ -> "?") manifest_slugs))),
          [ Text team; Text team ]
          @ List.map (fun slug -> Text slug) manifest_slugs )
    | None -> ("", [])
  in
  let season_id =
    match opening_season with
    | Some season -> field season "id"
    | None -> Int (-1)
  in
  let players =
    Sql.query db
      ~params:(season_id :: filter_params)
      (Printf.sprintf
         {|SELECT p.*, r."basis", r."offense", r."defense", r."shooting", r."playmaking",
              r."rebounding", r."durability", r."overall",
              opening."abbreviation" AS "openingTeam", o."rotationOrder" AS "openingOrder",
              o."isStarter" AS "openingStarter", live."abbreviation" AS "currentTeam",
              m."rotationOrder" AS "currentOrder", m."isStarter" AS "currentStarter", m."targetMinutes",
              c."salaryCost", c."status" AS "contractStatus", c."startSeasonYear", c."endSeasonYear",
              d."draftYear" AS "prospectYear", d."scoutingRank", d."scoutingNotes",
              fa."status" AS "freeAgencyStatus", fa."notes" AS "freeAgencyNotes", fa."bidRound",
              EXISTS (SELECT 1 FROM "FreeAgentAllowedTeam" WHERE "freeAgentId" = fa."id") AS "hasAllowedTeams",
              EXISTS (SELECT 1 FROM "FreeAgentBid" WHERE "freeAgentId" = fa."id") AS "hasBids"
          FROM "Player" p
          LEFT JOIN "PlayerRating" r ON r."playerId" = p."id"
          LEFT JOIN "OpeningRosterSpot" o ON o."playerId" = p."id"
          LEFT JOIN "Team" opening ON opening."id" = o."teamId"
          LEFT JOIN "RosterSpot" m ON m."playerId" = p."id"
          LEFT JOIN "Team" live ON live."id" = m."teamId"
          LEFT JOIN "PlayerContract" c ON c."playerId" = p."id"
          LEFT JOIN "DraftProspect" d ON d."playerId" = p."id"
          LEFT JOIN "FreeAgent" fa ON fa."playerId" = p."id" AND fa."seasonId" = ?
          %s|}
         filter)
  in
  let by_slug = Hashtbl.create 1024 in
  List.iter
    (fun player -> Hashtbl.replace by_slug (text player "slug") player)
    players;
  let history_query =
    {|SELECT h.*, t."abbreviation", t."isExpansion"
      FROM "HistoricalSeasonStat" h LEFT JOIN "Team" t ON t."id" = h."teamId"|}
  in
  let history =
    match team with
    | Some _ ->
        List.concat_map
          (fun player ->
            Sql.query db
              ~params:[ field player "id" ]
              (history_query ^ {| WHERE h."playerId" = ?|}))
          players
    | None -> Sql.query db history_query
  in
  let by_player = Hashtbl.create 1024 in
  List.iter
    (fun row ->
      let id = int row "playerId" in
      Hashtbl.replace by_player id
        (Option.value (Hashtbl.find_opt by_player id) ~default:[] @ [ row ]))
    history;
  let entries = List.map (fun (person : Inputs.person) -> person.slug) people in
  List.iter
    (fun player ->
      let slug = text player "slug" in
      report (List.mem slug entries)
        (slug ^ ": loaded player has no matching seed file"))
    players;
  let payroll = ref [] in
  List.iter
    (fun (entry : Inputs.person) ->
      let slug = entry.slug in
      match Hashtbl.find_opt by_slug slug with
      | None ->
          report false
            (entry.file
           ^ ": missing from the database; rebuild the scratch DB after changes"
            )
      | Some player ->
          let rows =
            Option.value
              (Hashtbl.find_opt by_player (int player "id"))
              ~default:[]
          in
          report
            (same_facts player entry.player)
            (entry.file
           ^ ": loaded bio differs from file; rebuild the scratch DB");
          report
            (Inputs.same_history rows entry.stats)
            (entry.file
           ^ ": loaded historical stats differ from file; rebuild the scratch \
              DB");
          report
            (equal
               (field player "openingSalaryCost")
               (Int (Ratings.salary_tier (field player "salary2025Usd"))))
            (slug ^ ": incorrect computed opening salary cost");
          List.iter
            (fun row ->
              let year = int row "seasonYear" and code = text row "teamCode" in
              if int row "minutes" > int row "games" * 48 then
                Printf.eprintf
                  "%s: verify overtime minutes for %d %s against the box scores\n"
                  slug year code;
              report
                (code = "TOT"
                || code = text row "abbreviation"
                   && not (truthy (field row "isExpansion")))
                (Printf.sprintf "%s: %d has invalid historical team %s" slug
                   year code))
            rows;
          let totals =
            Inputs.history_totals rows (fun valid message ->
                report valid (slug ^ ": " ^ message))
          in
          report
            (match field player "birthDate" with
            | Null -> true
            | Text date -> valid_date date
            | _ -> false)
            (slug ^ ": birthDate must be a calendar date in YYYY-MM-DD");
          if rows <> [] then begin
            report
              (List.for_all
                 (fun key -> truthy (field player key))
                 [ "nbaPlayerId"; "birthDate"; "heightInches"; "weightLbs" ])
              (slug
             ^ ": NBA history requires nbaPlayerId, birthDate, heightInches \
                and weightLbs");
            report
              (field player "noHistoryReason" = Null)
              (slug ^ ": omit noHistoryReason when providing history")
          end
          else
            report
              (sourced_reason (text player "noHistoryReason"))
              (slug ^ ": no NBA history requires a sourced noHistoryReason");
          report
            (same_facts player
               (Ratings.player_ratings player totals
                  (int_opt player "scoutingRank")))
            (slug ^ ": incorrect computed ratings");
          if entry.group = "players" then begin
            let ({ team; rotation_order; is_starter } : Inputs.assignment) =
              List.assoc slug rosters
            in
            report
              (text player "openingTeam" = team
              && int_opt player "openingOrder" = Some rotation_order
              && int_opt player "openingStarter" = Some is_starter)
              (Printf.sprintf "%s: expected opening assignment %s #%d" slug team
                 rotation_order);
            report
              (text player "currentTeam" = team
              && int_opt player "currentOrder" = Some rotation_order
              && int_opt player "currentStarter" = Some is_starter
              && field player "targetMinutes" = Null)
              (Printf.sprintf
                 "%s: expected current assignment %s #%d with no target minutes"
                 slug team rotation_order);
            report
              (match opening_season with
              | Some season ->
                  text player "contractStatus" = "ACTIVE"
                  && equal
                       (field player "startSeasonYear")
                       (field season "startYear")
                  && field player "endSeasonYear" = Null
                  && equal
                       (field player "salaryCost")
                       (field player "openingSalaryCost")
                  && int player "salaryCost" <= int season "maxIndividualSalary"
              | None -> false)
              (slug
             ^ ": expected an opening contract at the computed cost within the \
                individual maximum");
            report
              (field player "prospectYear" = Null
              && field player "freeAgencyStatus" = Null)
              (slug ^ ": unexpected pool membership");
            payroll :=
              ( team,
                Option.value (List.assoc_opt team !payroll) ~default:0
                + int player "openingSalaryCost" )
              :: List.remove_assoc team !payroll
          end
          else begin
            report
              (field player "openingTeam" = Null
              && field player "currentTeam" = Null
              && field player "contractStatus" = Null)
              (slug
             ^ ": an opening pool player must be unrostered and have no \
                contract");
            match entry.prospect with
            | Some prospect ->
                let year = int prospect "draftYear" in
                report
                  (field player "draftPickNumber" = Null
                  && equal (field player "draftYear")
                       (field player "prospectYear")
                  && List.mem year draft_years
                  && int_opt player "prospectYear" = Some year
                  && same_facts player prospect
                  && field player "freeAgencyStatus" = Null)
                  (Printf.sprintf
                     "%s: expected matching ranked prospect in the %d class"
                     slug year)
            | None ->
                report
                  (text player "freeAgencyStatus" = "AVAILABLE"
                  && field player "prospectYear" = Null
                  && int_opt player "bidRound" = Some 1
                  && field player "freeAgencyNotes" = Null
                  && (not (truthy (field player "hasAllowedTeams")))
                  && not (truthy (field player "hasBids")))
                  (slug
                 ^ ": expected an unrestricted 2026 free agent in round 1 with \
                    no notes or bids")
          end)
    people;
  List.iter
    (fun (team, total) ->
      let cap =
        match opening_season with
        | Some season -> int season "salaryCap"
        | None -> 0
      in
      report (total <= cap)
        (Printf.sprintf
           "%s: opening payroll %d exceeds cap %s; verify salaries or obtain a \
            dais-approved starting cap"
           team total
           (match opening_season with
           | Some season -> Value.to_string (field season "salaryCap")
           | None -> "undefined")))
    (List.rev !payroll)

let reference_rows ~seed_dir file =
  Text.tsv_rows (Text.read_utf8 (Filename.concat seed_dir file))

let check_boards db ~seed_dir draft_years report =
  List.iter
    (fun year ->
      let expected =
        reference_rows ~seed_dir (Printf.sprintf "prospects/board-%d.tsv" year)
        |> List.map (function
          | rank :: slug :: _ -> (int_of_string_opt rank, slug)
          | _ -> (None, ""))
      in
      let actual =
        Sql.query db ~params:[ Int year ]
          {|SELECT d.scoutingRank, p.slug FROM DraftProspect d JOIN Player p ON p.id=d.playerId
            WHERE d.draftYear=? ORDER BY d.scoutingRank|}
        |> List.map (fun row -> (int_opt row "scoutingRank", text row "slug"))
      in
      report (actual = expected)
        (Printf.sprintf "%d: prospects differ from pinned board" year))
    draft_years

let check_picks db ~seed_dir (picks : Inputs.pick_file list) required_teams mode
    team report =
  let rows =
    Sql.query db
      ~params:(match team with Some team -> [ Text team ] | None -> [])
      (Printf.sprintf
         {|SELECT p.*, original."abbreviation" AS "originalTeam", owner."abbreviation" AS "ownerTeam"
           FROM "DraftPick" p
           JOIN "Team" original ON original."id" = p."originalTeamId"
           LEFT JOIN "Team" owner ON owner."id" = p."ownerTeamId"
           %s|}
         (match team with
         | Some _ -> {|WHERE original."abbreviation" = ?|}
         | None -> ""))
  in
  let loaded = Inputs.group_by (fun row -> text row "originalTeam") rows in
  let files =
    List.map (fun (file : Inputs.pick_file) -> (file.original, file)) picks
  in
  List.iter
    (fun (abbreviation, _) ->
      report
        (List.mem_assoc abbreviation files)
        (abbreviation ^ ": loaded picks have no matching seed file"))
    loaded;
  List.iter
    (fun ({ pick_file; original; assets } : Inputs.pick_file) ->
      let rows = Option.value (List.assoc_opt original loaded) ~default:[] in
      let find asset =
        List.find_opt
          (fun row ->
            int row "draftYear" = int asset "draftYear"
            && int row "round" = int asset "round")
          (List.rev rows)
      in
      report
        (List.length rows = List.length assets
        && List.for_all
             (fun asset ->
               match find asset with
               | Some row ->
                   same_facts row asset
                   && field row "pickNumber" = Null
                   && field row "selectedProspectId" = Null
                   && (not (truthy (field row "moraleBoost")))
                   && field row "resolvedAt" = Null
                   && field row "resolutionNotes" = Null
               | None -> false)
             assets)
        (pick_file
       ^ ": loaded opening picks differ from file; rebuild the scratch DB"))
    picks;
  if mode = `Full then begin
    let all = List.concat_map snd loaded in
    let published =
      reference_rows ~seed_dir "draft-picks/published-2026.tsv"
      |> List.map (function
        | number :: round :: origin :: owner :: _ ->
            (int_of_string_opt number, int_of_string_opt round, origin, owner)
        | _ -> (None, None, "", ""))
    in
    let actual =
      List.filter (fun row -> field row "originalPickNumber" <> Null) all
      |> List.stable_sort (fun a b ->
          compare (int a "originalPickNumber") (int b "originalPickNumber"))
      |> List.map (fun row ->
          ( int_opt row "originalPickNumber",
            int_opt row "round",
            text row "originalTeam",
            text row "ownerTeam" ))
    in
    report (actual = published)
      "Opening assets differ from published 2026 draft order or ownership";
    let incomplete =
      List.filter
        (fun abbreviation ->
          (match List.assoc_opt abbreviation files with
            | Some file -> List.length file.assets <> 12
            | None -> true)
          ||
          match List.assoc_opt abbreviation loaded with
          | Some rows -> List.length rows <> 12
          | None -> true)
        required_teams
    in
    report (incomplete = [])
      ("Expected 12 draft picks per team for 2026–31; incomplete: "
      ^ String.concat ", " incomplete);
    let numbers =
      List.filter (fun row -> int row "draftYear" = 2026) all
      |> List.filter_map (fun row -> int_opt row "originalPickNumber")
    in
    let missing =
      List.init 60 (fun index -> index + 1)
      |> List.filter (fun n -> not (List.mem n numbers))
    in
    report (missing = [])
      ("Missing published 2026 original pick numbers: "
      ^ String.concat ", " (List.map string_of_int missing))
  end

let run db ~seed_dir (inputs : Inputs.inputs) rosters legacy_teams
    expansion_teams mode team =
  let opening = League.opening seed_dir in
  let draft_years = List.map (fun row -> int row "startYear") opening.seasons in
  let errors = ref [] in
  let report valid message = if not valid then errors := message :: !errors in
  let integrity =
    Sql.query db "PRAGMA integrity_check"
    |> List.map (fun row -> text row "integrity_check")
  in
  report (integrity = [ "ok" ])
    ("SQLite integrity check failed: " ^ String.concat "; " integrity);
  report
    (not (Sql.exists db "PRAGMA foreign_key_check"))
    "SQLite foreign key check failed";
  Provenance.check ~seed_dir inputs.people inputs.picks report mode;
  let opening_season =
    check_league db opening expansion_teams legacy_teams report
  in
  if team = None then
    report
      (not
         (Sql.exists db
            ~params:
              [
                (match opening_season with
                | Some s -> field s "id"
                | None -> Int (-1));
              ]
            "SELECT 1 FROM FreeAgent WHERE seasonId<>? LIMIT 1"))
      "Expected no future free-agent listings";
  check_people db inputs.people rosters opening_season team draft_years report;
  check_picks db ~seed_dir inputs.picks
    (List.sort_uniq String.compare (legacy_teams @ expansion_teams))
    mode team report;
  if mode = `Full then begin
    List.iter
      (fun table ->
        report
          (not
             (Sql.exists db
                (Printf.sprintf {|SELECT 1 FROM "%s" LIMIT 1|} table)))
          ("Expected no opening " ^ table ^ " rows"))
      [
        "Game";
        "PlayoffSeries";
        "Injury";
        "Trade";
        "LeagueTransaction";
        "PopularityLog";
      ];
    let roster_min = int opening.settings "rosterMin"
    and roster_max = int opening.settings "rosterMax" in
    let outside =
      Sql.exists db
        ~params:[ Int roster_min; Int roster_max ]
        {|SELECT t.abbreviation FROM Team t LEFT JOIN OpeningRosterSpot o ON t.id=o.teamId
          WHERE NOT t.isExpansion GROUP BY t.id HAVING count(o.playerId) NOT BETWEEN ? AND ?|}
    in
    report
      ((not outside) && roster_max >= 12)
      "Configured roster limits cannot accommodate the opening draft and \
       rosters";
    check_boards db ~seed_dir draft_years report;
    let present =
      List.filter_map
        (fun (person : Inputs.person) ->
          if person.group = "players" then Some person.slug else None)
        inputs.people
    in
    let missing =
      List.filter (fun (slug, _) -> not (List.mem slug present)) rosters
      |> List.map fst
    in
    report (missing = [])
      (Printf.sprintf "Missing %d of 450 opening players; first missing: %s"
         (List.length missing)
         (String.concat ", " (List.filteri (fun index _ -> index < 12) missing)));
    List.iter
      (fun year ->
        let count =
          List.length
            (List.filter
               (fun (person : Inputs.person) ->
                 match person.prospect with
                 | Some prospect -> int prospect "draftYear" = year
                 | None -> false)
               inputs.people)
        in
        report
          (count >= minimum_prospects)
          (Printf.sprintf "Expected at least %d prospects for %d, found %d"
             minimum_prospects year count))
      draft_years;
    let count =
      List.length
        (List.filter
           (fun (person : Inputs.person) -> person.group = "free-agents")
           inputs.people)
    in
    report
      (count >= minimum_free_agents)
      (Printf.sprintf "Expected at least %d opening free agents, found %d"
         minimum_free_agents count)
  end;
  List.rev !errors
