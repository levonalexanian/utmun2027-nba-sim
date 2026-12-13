open Lwt.Syntax
open Harness
open Api_json
module Value = Seed.Value

let seed_path, executable =
  match Sys.argv with
  | [| _; seed; executable |] ->
      let absolute path =
        if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
        else path
      in
      (absolute seed, absolute executable)
  | _ ->
      prerr_endline "Usage: integration_test SEED_DB EXECUTABLE";
      exit 2

let ( / ) = Filename.concat
let sprintf = Printf.sprintf
let num value = string_of_int (int value)
let read_file path = In_channel.with_open_bin path In_channel.input_all

let write_file path contents =
  Out_channel.with_open_bin path (fun channel ->
      Out_channel.output_string channel contents)

let rec remove path =
  match Unix.lstat path with
  | { Unix.st_kind = Unix.S_DIR; _ } ->
      Array.iter (fun name -> remove (path / name)) (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let path_exists path =
  match Unix.lstat path with _ -> true | exception Unix.Unix_error _ -> false

let rec copy source target =
  if Sys.is_directory source then begin
    Unix.mkdir target 0o755;
    Array.iter
      (fun name -> copy (source / name) (target / name))
      (Sys.readdir source)
  end
  else write_file target (read_file source)

let listing directory =
  List.sort String.compare (Array.to_list (Sys.readdir directory))

let sorted values = List.sort compare values
let teams_of values = List.map (fun row -> str (row $ "team")) values
let abbreviations values = map (fun team -> str (team $ "abbreviation")) values
let vint value = Value.Int (int value)
let vtext value = Value.Text (str value)

let vjson (value : Api_json.t) =
  match value with
  | `Null -> Value.Null
  | `String text -> Value.Text text
  | value -> Value.Int (int value)

let json_of_value : Value.t -> Api_json.t = function
  | Value.Null -> null
  | Int value -> i value
  | Float value -> `Float value
  | Text value -> s value

let field_of row key = json_of_value (Value.field row key)

let header reply name =
  match Api_http.header reply name with
  | Some value -> value
  | None -> Expect.fail "Expected a %s header" name

let error_code value = value $ "error" $ "code"
let error_field value = value $ "error" $ "details" $ "field"

let encode_component text =
  String.to_seq text
  |> Seq.map (function
    | ( 'A' .. 'Z'
      | 'a' .. 'z'
      | '0' .. '9'
      | '-' | '_' | '.' | '!' | '~' | '*' | '\'' | '(' | ')' ) as c ->
        String.make 1 c
    | c -> sprintf "%%%02X" (Char.code c))
  |> List.of_seq |> String.concat ""

let pragma_check db =
  Expect.string ~what:"quick_check" "ok"
    (Value.text (Database.one db "PRAGMA quick_check") "quick_check");
  Expect.strings ~what:"foreign key violations" []
    (Database.rows_as_strings (Database.query db "PRAGMA foreign_key_check"))

let rows_equal ?(what = "rows") expected actual =
  if expected <> actual then
    Expect.fail "Expected %s:\n%s\ngot:\n%s" what
      (String.concat "\n" (Database.rows_as_strings expected))
      (String.concat "\n" (Database.rows_as_strings actual))

let row_option_equal ?(what = "row") expected actual =
  rows_equal ~what (Option.to_list expected) (Option.to_list actual)

type tradable = {
  pick_id : int;
  abbreviation : string;
  year : int;
  round : int;
  original_team : string;
}

type context = { api : Api_http.t; tradable : tradable option }

let tradable_of context =
  match context.tradable with
  | Some tradable -> tradable
  | None -> Expect.fail "Expected the synthetic fixture"

let run_case ?(synthetic = true) run =
  let scratch = Filename.temp_dir "nba-api-test-" "" in
  Lwt.finalize
    (fun () ->
      let db_path = scratch / "league.db" in
      let snapshot_dir = scratch / "office-snapshots" in
      let fixture = Fixture.prepare ~synthetic seed_path db_path in
      let tradable =
        Option.map
          (fun (fixture : Fixture.t) ->
            Database.with_db db_path (fun db ->
                let row =
                  Database.one db
                    ~params:[ Value.Int fixture.tradable_pick ]
                    {|SELECT d.id,t.abbreviation,d.draftYear AS year,d.round,o.abbreviation AS originalTeam
                      FROM DraftPick d JOIN Team t ON d.ownerTeamId=t.id JOIN Team o ON d.originalTeamId=o.id
                      WHERE d.id=?|}
                in
                {
                  pick_id = Value.int row "id";
                  abbreviation = Value.text row "abbreviation";
                  year = Value.int row "year";
                  round = Value.int row "round";
                  original_team = Value.text row "originalTeam";
                }))
          fixture
      in
      let* api = Api_http.serve ~executable ~db_path ~snapshot_dir () in
      Lwt.finalize
        (fun () ->
          Lwt.catch
            (fun () ->
              let* () = run { api; tradable } in
              Api_http.database api pragma_check;
              Lwt.return_unit)
            (fun error ->
              prerr_endline (Api_http.log api);
              Lwt.reraise error))
        (fun () -> Api_http.stop api))
    (fun () ->
      remove scratch;
      Lwt.return_unit)

let auth_and_public_limits { api; _ } =
  let call = Api_http.call api in
  let other_ip = [ ("CF-Connecting-IP", "192.0.2.11") ] in
  let* _ = call ~headers:other_ip "/standings" in
  let* _ = call ~headers:other_ip "/schedule" in
  let window () = Float.to_int (Unix.gettimeofday () /. 10.) in
  let* () =
    Lwt_list.iter_s
      (fun budget ->
        let auth = budget = 10 in
        let rec attempt n =
          ok "the HTTP burst to complete in one window" (n < 3);
          let ip =
            ( "CF-Connecting-IP",
              sprintf "192.0.2.%d" ((if auth then 20 else 30) + n) )
          in
          let headers =
            if auth then [ ip; ("Authorization", "Bearer invalid-test-token") ]
            else [ ip ]
          in
          let start = window () in
          let* () =
            Lwt_list.iter_s
              (fun _ ->
                Lwt_list.iter_p
                  (fun j ->
                    if auth then begin
                      let* denied = call ~headers ~code:401 "/admin/overview" in
                      str_is ~what:"error code" "UNAUTHORIZED"
                        (error_code denied.value);
                      Lwt.return_unit
                    end
                    else
                      Lwt.map ignore
                        (call ~headers
                           (if j mod 2 = 1 then "/schedule" else "/standings")))
                  (List.init 10 Fun.id))
              (List.init Stdlib.(budget / 10) Fun.id)
          in
          let* limited =
            Lwt.catch
              (fun () ->
                let* limited =
                  call ~headers ~code:429
                    (if auth then "/admin/overview" else "/teams")
                in
                str_is ~what:"error code" "RATE_LIMITED"
                  (error_code limited.value);
                ok "a positive Retry-After"
                  (match float_of_string_opt (header limited "retry-after") with
                  | Some seconds -> seconds > 0.
                  | None -> false);
                Lwt.return true)
              (fun error ->
                if start <> window () then Lwt.return false
                else Lwt.reraise error)
          in
          if not limited then attempt (n + 1)
          else
            Lwt.map ignore (call ~admin:true ~headers:[ ip ] "/admin/overview")
        in
        attempt 0)
      [ 10; 1200 ]
  in
  let* _ = call ~headers:other_ip ~code:401 "/admin/overview" in
  let* _ = call ~headers:other_ip "/standings" in
  Lwt.return_unit

let public_and_recovery { api; _ } =
  let call = Api_http.call api and get = Api_http.get api in
  let admin = Api_http.admin api and write = Api_http.write api in
  let database use = Api_http.database api use in
  let snapshot_dir = api.snapshot_dir and db_path = api.db_path in
  let* teams_response = call "/teams" in
  let teams = teams_response.value $ "teams" in
  Expect.int ~what:"teams" 32 (length teams);
  Expect.matching ~what:"cache-control" (Expect.regexp "^public,")
    (header teams_response "cache-control");
  let etag = header teams_response "etag" in
  let* weak =
    call ~headers:[ ("If-None-Match", "W/" ^ etag) ] ~code:304 "/teams"
  in
  same ~what:"304 body" null weak.value;
  let* standings = get "/standings" in
  let conferences = standings $ "conferences"
  and divisions = standings $ "divisions" in
  same ~what:"conferences"
    (strs [ "EAST"; "WEST" ])
    (l (map (fun g -> g $ "conference") conferences));
  List.iter
    (fun conference ->
      Expect.int ~what:"conference size" 16 (length (conference $ "teams"));
      Expect.strings ~what:"conference teams"
        (sorted
           (abbreviations
              (l (filter (by "conference" (conference $ "conference")) teams))))
        (sorted (teams_of (list (conference $ "teams")))))
    (list conferences);
  Expect.int ~what:"divisions" 6 (length divisions);
  List.iter
    (fun division ->
      Expect.strings ~what:"division teams"
        (sorted
           (abbreviations
              (l
                 (filter
                    (fun team ->
                      equal (team $ "conference") (division $ "conference")
                      && equal (team $ "division") (division $ "division"))
                    teams))))
        (sorted (teams_of (list (division $ "teams")))))
    (list divisions);
  Expect.strings ~what:"all division teams"
    (sorted (abbreviations teams))
    (sorted
       (List.concat_map
          (fun d -> teams_of (list (d $ "teams")))
          (list divisions)));
  let* schedule = get "/schedule?team=LAL&limit=2" in
  same ~what:"games" (l []) (schedule $ "games");
  let* lal = get "/teams/LAL" in
  int_is ~what:"roster count" 15 (lal $ "cap" $ "rosterCount");
  database (fun db ->
      Database.exec db
        {|UPDATE Player SET position='PG' WHERE slug='api-fixture-bos-1';
          UPDATE Player SET secondaryPosition='PG' WHERE slug='api-fixture-bos-2';|});
  let search = "/players?q=fixture%20bos&position=PG&limit=1" in
  let* page = get search in
  same ~what:"players"
    (strs [ "api-fixture-bos-1" ])
    (l (map (fun p -> p $ "slug") (page $ "players")));
  int_is ~what:"nextOffset" 1 (page $ "nextOffset");
  let* next = get (search ^ "&offset=" ^ num (page $ "nextOffset")) in
  same ~what:"players"
    (strs [ "api-fixture-bos-2" ])
    (l (map (fun p -> p $ "slug") (next $ "players")));
  same ~what:"nextOffset" null (next $ "nextOffset");
  let* () =
    Lwt_list.iter_s
      (fun name ->
        let* found =
          get
            (sprintf "/players?q=%s&position=SF&limit=1" (encode_component name))
        in
        str_is ~what:("search " ^ name) "jose-nunez"
          (first (found $ "players") $ "slug");
        Lwt.return_unit)
      [ "josé núñez"; "Jose Nunez"; "NUÑEZ" ]
  in
  let* leaders = get "/leaders?stat=PTS" in
  int_is ~what:"minGames" 1 (leaders $ "minGames");
  let* playoffs = get "/playoffs" in
  same ~what:"series" (l []) (playoffs $ "series");
  let* folded = get ("/players?q=" ^ encode_component "DORDE ŁUKASZ") in
  same ~what:"folded name"
    (strs [ "display-name-fixture" ])
    (l (map (fun p -> p $ "slug") (folded $ "players")));
  let* draft = get "/draft?season=2026" in
  int_is ~what:"draft year" 2026 (draft $ "year");
  let* _ = call ~code:400 "/draft?season=2026&year=2027" in
  let* free_agents = get "/free-agents" in
  ok "the first fixture free agent is listed"
    (exists
       (fun row ->
         equal
           (row $ "player" $ "slug")
           (s (List.nth Fixture.fixture_players 0)))
       (free_agents $ "freeAgents"));
  let* transactions = get "/transactions?team=LAL" in
  same ~what:"transactions" (l []) (transactions $ "transactions");
  let* popularity = get "/popularity" in
  same ~what:"history" (l []) (popularity $ "history");
  let* _ = call ~code:404 "/popularity?season=2027" in
  let* _ = call ~code:404 "/games/999999" in
  let* _ = call ~code:400 "/players?limit=0" in
  let* _ = call ~code:404 "/not-a-route" in
  let* _ = call ~code:401 "/admin/not-a-route" in
  let* _ = call ~admin:true ~code:404 "/admin/not-a-route" in
  let* denied = call ~meth:`POST ~code:405 "/teams" in
  Expect.string ~what:"allow" "GET" (header denied "allow");
  let* denied = call ~admin:true ~meth:`DELETE ~code:405 "/admin/trades" in
  Expect.string ~what:"allow" "GET, POST" (header denied "allow");
  let* () =
    Lwt_list.iter_s
      (fun route ->
        let* denied =
          call ~admin:true ~meth:`DELETE ~code:405 ("/admin" ^ route)
        in
        Expect.string ~what:"allow" "POST" (header denied "allow");
        let* denied = call ~admin:true ~code:405 ("/admin" ^ route) in
        Expect.string ~what:"allow" "POST" (header denied "allow");
        Lwt.return_unit)
      [ "/draft/picks/undo"; "/trades/approve"; "/expansion/picks/undo" ]
  in
  let* () =
    Lwt_list.iter_s
      (fun route ->
        Lwt.map ignore
          (call ~admin:true ~code:400 ("/admin" ^ route ^ "?unexpected=1")))
      [ "/simulate/1"; "/dump" ]
  in
  let* () =
    Lwt_list.iter_s
      (fun route ->
        Lwt.map ignore
          (call ~admin:true ~body:empty ~code:400
             ("/admin" ^ route ^ "?unexpected=1")))
      [ "/snapshots/1/rollback"; "/audit/1/undo" ]
  in
  let* _ =
    call ~admin:true ~code:400 ("/admin/overview?x=" ^ String.make 2100 'a')
  in
  let* _ = call ~code:400 ("/health?x=" ^ String.make 2100 'a') in
  let* unsupported =
    call ~admin:true ~body:empty ~code:415
      ~headers:[ ("Content-Type", "text/plain") ]
      "/admin/popularity"
  in
  str_is ~what:"error code" "UNSUPPORTED_MEDIA_TYPE"
    (error_code unsupported.value);
  let* _ =
    call ~admin:true
      ~body:(o [ ("mode", s "DAY") ])
      ~code:409
      ~headers:[ ("Content-Type", "Application/JSON; charset=utf-8") ]
      "/admin/simulate/preview"
  in
  let* _ = call "/health" in
  let* () =
    Lwt_list.iter_s
      (fun headers ->
        Lwt_list.iter_s
          (fun (meth, path, body) ->
            let* denial =
              call ~meth ?body
                ~headers:(headers @ [ ("CF-Connecting-IP", "192.0.2.5") ])
                ~code:401 ("/admin" ^ path)
            in
            Expect.string ~what:"www-authenticate" "Bearer"
              (header denial "www-authenticate");
            Expect.string_opt ~what:"content-disposition" None
              (Api_http.header denial "content-disposition");
            Lwt.return_unit)
          [
            ( `POST,
              "/popularity",
              Some (o [ ("value", i 56); ("reason", s "Unauthorized") ]) );
            (`PUT, "/teams/LAL/staff/HEAD_COACH", Some (o [ ("quality", i 9) ]));
            ( `PATCH,
              "/settings",
              Some (o [ ("rosterMax", i 16); ("reason", s "Unauthorized") ]) );
            (`GET, "/dump", None);
          ])
      [ []; [ ("Authorization", "Bearer incorrect") ] ]
  in
  let padded =
    let text = {|{"value":56,"reason":"Boundary edit"}|} in
    text ^ String.make (65536 - String.length text) ' '
  in
  let* () =
    Lwt_list.iter_s
      (fun raw ->
        let* invalid = call ~admin:true ~raw ~code:400 "/admin/popularity" in
        str_is ~what:"error code" "INVALID_REQUEST" (error_code invalid.value);
        Lwt.return_unit)
      [ "{"; {|{"value":56,"value":58,"reason":"Duplicate"}|} ]
  in
  let* () =
    Lwt_list.iter_s
      (fun send ->
        let* large = send () in
        str_is ~what:"error code" "PAYLOAD_TOO_LARGE"
          (error_code large.Api_http.value);
        Lwt.return_unit)
      [
        (fun () ->
          call ~admin:true ~raw:(padded ^ " ") ~code:413 "/admin/popularity");
        (fun () ->
          call ~admin:true
            ~chunks:
              [
                String.sub padded 0 65530;
                String.sub padded 65530 (String.length padded - 65530) ^ " ";
              ]
            ~code:413 "/admin/popularity");
      ]
  in
  let* audit = admin "/audit" in
  same ~what:"audit entries" (l []) (audit $ "entries");
  let* status = get "/status" in
  int_is ~what:"popularity" 50 (status $ "popularity");
  let* _ = call ~code:401 "/admin/overview" in
  let* _ =
    call
      ~headers:[ ("Authorization", "Bearer wrong") ]
      ~code:401 "/admin/settings"
  in
  let* overview = admin "/overview" in
  str_is ~what:"phase" "EXPANSION_DRAFT" (overview $ "status" $ "phase");
  let* settings = admin "/settings" in
  same ~what:"settings"
    (ints [ 45; 4; 12; 15 ])
    (l
       [
         settings $ "salaryCap";
         settings $ "maxIndividualSalary";
         settings $ "rosterMin";
         settings $ "rosterMax";
       ]);
  let* _ =
    write ~code:400 ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("salaryCap", i 46);
           ("reason", s "Rehearsal cap");
         ])
  in
  let* invalid =
    write ~code:400 ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("rosterMax", null);
           ("reason", s "Null setting");
         ])
  in
  str_is ~what:"field" "rosterMax" (error_field invalid);
  let* _ =
    write ~code:409 ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("rosterMax", settings $ "rosterMax");
           ("reason", s "Unchanged setting");
         ])
  in
  let* snapshots = admin "/snapshots" in
  same ~what:"snapshots" (l []) (snapshots $ "snapshots");
  ok "no snapshot directory yet" (not (path_exists snapshot_dir));
  write_file snapshot_dir "obstruct checkpoint";
  let* _ =
    write ~code:500 "/popularity"
      (o [ ("value", i 56); ("reason", s "Failed checkpoint") ])
  in
  let* audit = admin "/audit" in
  same ~what:"audit entries" (l []) (audit $ "entries");
  let* overview = admin "/overview" in
  int_is ~what:"popularity" 50 (overview $ "status" $ "popularity");
  Expect.int ~what:"popularity log rows" 0
    (database (fun db ->
         Value.int (Database.one db "SELECT count(*) n FROM PopularityLog") "n"));
  Unix.unlink snapshot_dir;
  let* boundary = call ~admin:true ~raw:padded "/admin/popularity" in
  int_is ~what:"newValue" 56 (boundary.value $ "data" $ "newValue");
  let undo ?code entry =
    write ?code ("/audit/" ^ num (entry $ "auditId") ^ "/undo") empty
  in
  let* _ = undo boundary.value in
  let* status = get "/status" in
  int_is ~what:"popularity" 50 (status $ "popularity");
  let* cap_change =
    write ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("salaryCap", i 46);
           ("reason", s "Rehearsal cap");
           ("confirmation", s "CAPS");
         ])
  in
  same ~what:"undoable" (b true) (cap_change $ "undoable");
  let* _ = undo cap_change in
  let* settings_after = admin "/settings" in
  int_is ~what:"salaryCap" 45 (settings_after $ "salaryCap");
  let* temporary =
    write "/popularity"
      (o [ ("value", i 52); ("reason", s "Check immediate Undo") ])
  in
  same ~what:"undoable" (b true) (temporary $ "undoable");
  let* _ =
    write ~code:201 "/snapshots"
      (o [ ("reason", s "Keep Undo across a manual snapshot") ])
  in
  let* _ = undo temporary in
  let* status = get "/status" in
  int_is ~what:"popularity" 50 (status $ "popularity");
  let* to_skip =
    write ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("salaryCap", i 46);
           ("reason", s "Older checkpoint");
           ("confirmation", s "CAPS");
         ])
  in
  let* snap =
    write ~code:201 "/snapshots" (o [ ("reason", s "Before test adjustment") ])
  in
  let snap_id = num (snap $ "auditId") in
  let* status = call "/status" in
  let* edit =
    write "/popularity"
      (o
         [
           ("value", i 55);
           ("reason", s "Rehearsal adjustment");
           ("actorNote", s "Office");
         ])
  in
  int_is ~what:"newValue" 55 (edit $ "data" $ "newValue");
  same ~what:"undoable" (b true) (edit $ "undoable");
  let* _ = undo ~code:409 to_skip in
  let* changed =
    call ~headers:[ ("If-None-Match", header status "etag") ] "/status"
  in
  int_is ~what:"popularity" 55 (changed.value $ "popularity");
  ok "a new etag" (header changed "etag" <> header status "etag");
  let* audited = admin "/audit?kind=POPULARITY_EDIT" in
  str_is ~what:"actorNote" "Office" (first (audited $ "entries") $ "actorNote");
  same ~what:"hasSnapshot" (b true) (first (audited $ "entries") $ "hasSnapshot");

  let* concurrent =
    Lwt_list.map_p
      (fun index ->
        let* reply =
          call ~admin:true
            ~body:
              (o
                 [
                   ("value", i (61 + index));
                   ("reason", s (sprintf "Queued edit %d" index));
                 ])
            "/admin/popularity"
        in
        Lwt.return reply.value)
      (List.init 8 Fun.id)
  in
  Expect.int ~what:"distinct audit ids" 8
    (distinct (List.map (fun row -> int (row $ "auditId")) concurrent));
  let* queue = admin "/audit?kind=POPULARITY_EDIT&limit=8" in
  let audited_queue = List.rev (list (queue $ "entries")) in
  let submitted =
    List.mapi (fun index row -> (int (row $ "auditId"), 61 + index)) concurrent
  in
  List.iter
    (fun row ->
      same ~what:"queued value"
        (opt_int (List.assoc_opt (int (row $ "id")) submitted))
        (row $ "after" $ "newValue"))
    audited_queue;
  let last_queued = List.nth audited_queue (List.length audited_queue - 1) in
  let* status_now = get "/status" in
  same ~what:"popularity"
    (last_queued $ "after" $ "newValue")
    (status_now $ "popularity");
  int_is ~what:"first before" 55 (List.hd audited_queue $ "before");
  List.iteri
    (fun index row ->
      if index > 0 then
        same ~what:"chained before"
          (List.nth audited_queue (index - 1) $ "after" $ "newValue")
          (row $ "before"))
    audited_queue;
  let* _ = undo ~code:404 edit in
  let* snapshots = admin "/snapshots" in
  ok "the snapshot is listed"
    (exists (by "id" (snap $ "auditId")) (snapshots $ "snapshots"));
  let* preview = admin ("/snapshots/" ^ snap_id ^ "?limit=2") in
  Expect.int ~what:"affected entries" 2 (length (preview $ "affectedEntries"));
  int_is ~what:"nextOffset" 2 (preview $ "nextOffset");
  let* newest_popularity = get "/popularity?limit=2" in
  Expect.int ~what:"history" 2 (length (newest_popularity $ "history"));
  same ~what:"value"
    (last (newest_popularity $ "history") $ "newValue")
    (newest_popularity $ "value");
  int_is ~what:"nextOffset" 2 (newest_popularity $ "nextOffset");
  let edits =
    List.sort
      (fun a b -> compare (int (b $ "auditId")) (int (a $ "auditId")))
      (edit :: concurrent)
  in
  let rec pages offset =
    let* page =
      admin (sprintf "/snapshots/%s?limit=2&offset=%d" snap_id offset)
    in
    let* popularity = get (sprintf "/popularity?limit=2&offset=%d" offset) in
    let page_slice = slice offset (offset + 2) edits in
    same ~what:"affected ids"
      (l
         (List.map
            (fun row -> row $ "auditId")
            (slice offset (offset + 2) (edits @ [ snap ]))))
      (l (map (fun row -> row $ "id") (page $ "affectedEntries")));
    same ~what:"history page"
      (l (List.map (fun row -> row $ "data") (List.rev page_slice)))
      (popularity $ "history");
    same ~what:"nextOffset"
      (if offset + 2 < List.length edits then i (offset + 2) else null)
      (page $ "nextOffset");
    same ~what:"popularity nextOffset" (page $ "nextOffset")
      (popularity $ "nextOffset");
    match page $ "nextOffset" with
    | `Null -> Lwt.return_unit
    | next -> pages (int next)
  in
  let* () = pages 0 in
  let rollback_path = "/snapshots/" ^ snap_id ^ "/rollback" in
  let* _ =
    write ~code:400 rollback_path
      (o [ ("confirmation", s "DROP"); ("reason", s "Wrong confirmation") ])
  in
  let snapshot_file =
    database (fun db ->
        Value.text
          (Database.one db
             ~params:[ vint (snap $ "auditId") ]
             "SELECT snapshotFile FROM LeagueTransaction WHERE id=?")
          "snapshotFile")
  in
  let set_snapshot_file name =
    database (fun db ->
        Seed.Sql.run db
          ~params:[ Value.Text name; vint (snap $ "auditId") ]
          "UPDATE LeagueTransaction SET snapshotFile=? WHERE id=?")
  in
  let tampered = snapshot_dir / "tampered.db" in
  copy (snapshot_dir / snapshot_file) tampered;
  set_snapshot_file "tampered.db";
  let* detail = admin ("/snapshots/" ^ snap_id) in
  same ~what:"recoverable" (b false) (detail $ "snapshot" $ "recoverable");
  let rollback_body reason =
    o
      [
        ("revision", preview $ "revision");
        ("confirmation", s "ROLLBACK");
        ("reason", s reason);
      ]
  in
  let* _ =
    write ~code:404 rollback_path (rollback_body "Invalid recovery point")
  in
  let* overview = admin "/overview" in
  same ~what:"popularity"
    (newest_popularity $ "value")
    (overview $ "status" $ "popularity");
  Unix.unlink tampered;
  set_snapshot_file snapshot_file;
  let original = snapshot_dir / snapshot_file in
  Unix.rename original (original ^ ".missing");
  let* detail = admin ("/snapshots/" ^ snap_id) in
  same ~what:"recoverable" (b false) (detail $ "snapshot" $ "recoverable");
  let* snapshots = admin "/snapshots" in
  same ~what:"listed recoverable" (b false)
    (find (by "id" (snap $ "auditId")) (snapshots $ "snapshots") $ "recoverable");
  let* _ =
    write ~code:404 rollback_path (rollback_body "Missing recovery point")
  in
  write_file original "invalid SQLite page";
  let* snapshots = admin "/snapshots" in
  same ~what:"listed recoverable" (b true)
    (find (by "id" (snap $ "auditId")) (snapshots $ "snapshots") $ "recoverable");
  let* corrupt_preview =
    call ~admin:true ~code:409 ("/admin/snapshots/" ^ snap_id)
  in
  str_is ~what:"error code" "SNAPSHOT_INVALID"
    (error_code corrupt_preview.value);
  let* rejected =
    write ~code:409 rollback_path (rollback_body "Invalid recovery point")
  in
  str_is ~what:"error code" "SNAPSHOT_INVALID" (error_code rejected);
  Unix.rename (original ^ ".missing") original;
  let* rolled_back = write rollback_path (rollback_body "Rehearsal") in
  let* status = get "/status" in
  int_is ~what:"popularity" 50 (status $ "popularity");
  let* audit = admin "/audit" in
  ok "the edit is rolled back"
    (truthy
       (find (by "id" (edit $ "auditId")) (audit $ "entries") $ "rolledBackById"));
  let* points =
    Lwt_list.map_s
      (fun index ->
        write ~code:201 "/snapshots"
          (o [ ("reason", s (sprintf "Retention check %d" index)) ]))
      (List.init 9 Fun.id)
  in
  let* retained = admin "/snapshots" in
  let retained = retained $ "snapshots" in
  Expect.int ~what:"retained snapshots" 9 (length retained);
  Expect.int ~what:"snapshot files" 9 (List.length (listing snapshot_dir));
  ok "the rollback snapshot is retained"
    (exists (by "id" (rolled_back $ "auditId")) retained);
  let first_point = List.hd points in
  let* created = admin "/audit?kind=SNAPSHOT_CREATED" in
  same ~what:"hasSnapshot" (b false)
    (find (by "id" (first_point $ "auditId")) (created $ "entries")
    $ "hasSnapshot");
  let* _ =
    call ~admin:true ~code:404
      ("/admin/snapshots/" ^ num (first_point $ "auditId"))
  in
  let export_state db =
    Database.one db
      ~params:[ vint (edit $ "auditId") ]
      {|SELECT t.id,t.notes,s.salaryCap,edit.rolledBackById FROM LeagueTransaction t
        JOIN SimSeason s ON s.id=t.seasonId JOIN LeagueTransaction edit ON edit.id=?
        ORDER BY t.id DESC LIMIT 1|}
  in
  let live = database export_state in
  same ~what:"latest transaction"
    (List.nth points 8 $ "auditId")
    (field_of live "id");
  Expect.matching ~what:"notes"
    (Expect.regexp "Retention check 8")
    (Value.text live "notes");
  Expect.int ~what:"salaryCap" 46 (Value.int live "salaryCap");
  same ~what:"rolledBackById" (rolled_back $ "auditId")
    (field_of live "rolledBackById");
  let* exported = Api_http.dump api in
  Expect.int ~what:"dump status" 200 exported.status;
  Expect.matching ~what:"content-disposition"
    (Expect.regexp {|nba-sim-.*\.db|})
    (Option.value (Fetch.header exported "content-disposition") ~default:"");
  Expect.string_opt ~what:"cache-control" (Some "private, no-store")
    (Fetch.header exported "cache-control");
  let dump_path = Filename.dirname db_path / "exported.db" in
  write_file dump_path exported.body;
  Database.with_db ~read_only:true dump_path (fun backup ->
      rows_equal ~what:"exported state" [ live ] [ export_state backup ];
      Expect.string ~what:"quick_check" "ok"
        (Value.text (Database.one backup "PRAGMA quick_check") "quick_check");
      Expect.string ~what:"name" "José Núñez"
        (Value.text
           (Database.one backup
              "SELECT name FROM Player WHERE slug='jose-nunez'")
           "name"));
  let* limited = call ~admin:true ~code:429 "/admin/dump" in
  ok "a Retry-After header"
    (Option.is_some (Api_http.header limited "retry-after"));
  let* _ = call ~headers:[ ("If-None-Match", etag) ] ~code:304 "/teams" in
  Lwt_list.iter_p
    (fun _ ->
      let* response =
        call ~headers:[ ("If-None-Match", etag) ] ~code:304 "/teams"
      in
      Expect.string ~what:"etag" etag (header response "etag");
      Lwt.return_unit)
    (List.init 100 Fun.id)

let expansion ?(recovery = false) api teams =
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api and advance = Api_http.advance api in
  let database use = Api_http.database api use in
  let* expansion_state = admin "/expansion" in
  Expect.int ~what:"protections" 30 (length (expansion_state $ "protections"));
  let* _ = write ~code:409 "/expansion/lock" empty in
  let* _ = advance ~code:409 "EXPANSION_DRAFT" in
  let protected_players = ref [] in
  let existing =
    filter (fun team -> not (truthy (team $ "isExpansion"))) teams
  in
  let* rosters =
    Lwt_list.map_p
      (fun team -> get ("/teams/" ^ str (team $ "abbreviation")))
      existing
  in
  let* () =
    Lwt_list.iter_s
      (fun view ->
        let player_slugs = List.map slug (take 8 (list (view $ "roster"))) in
        List.iter
          (fun slug ->
            if not (List.mem slug !protected_players) then
              protected_players := !protected_players @ [ slug ])
          player_slugs;
        Lwt.map ignore
          (write ~meth:`PUT
             ("/expansion/protections/" ^ str (view $ "team" $ "abbreviation"))
             (o [ ("playerSlugs", strs player_slugs) ])))
      rosters
  in
  let* _ = write "/expansion/lock" empty in
  let* toss = write "/expansion/coin-toss" empty in
  let state = ref (toss $ "data") in
  ok "an expansion team wins the coin toss"
    (List.mem (str (!state $ "firstTeam")) [ "SEA"; "LVJ" ]);
  same ~what:"onTheClock" (!state $ "firstTeam") (!state $ "onTheClock");
  let* _ = write ~code:409 "/expansion/coin-toss" empty in
  if recovery then begin
    let first = Api_json.first (!state $ "available") in
    let another =
      find
        (fun p ->
          equal (p $ "team") (first $ "team")
          && not (equal (p $ "slug") (first $ "slug")))
        (!state $ "available")
    in
    let reject_ineligible slug =
      let roster () =
        database (fun db ->
            Database.query db "SELECT * FROM RosterSpot ORDER BY playerId")
      in
      let before = roster () in
      let* denied =
        write ~code:409 "/expansion/picks"
          (o [ ("playerSlug", s slug); ("team", !state $ "onTheClock") ])
      in
      str_is ~what:"field" "playerSlug" (error_field denied);
      rows_equal ~what:"rosters" before (roster ());
      let* current = admin "/expansion" in
      same ~what:"expansion state" !state current;
      Lwt.return_unit
    in
    let* () = reject_ineligible (List.hd !protected_players) in
    let roster_and_contract () =
      database (fun db ->
          Seed.Sql.query_one db
            ~params:[ vint (first $ "id") ]
            {|SELECT r.*,c.status,c.salaryCost,c.startSeasonYear,c.endSeasonYear
              FROM RosterSpot r JOIN PlayerContract c ON c.playerId=r.playerId WHERE r.playerId=?|})
    in
    let original = roster_and_contract () in
    let original_row = Option.get original in
    let* _ =
      write ~code:400 "/expansion/picks"
        (o [ ("playerSlug", first $ "slug"); ("team", s "BOS") ])
    in
    let* checkpoint =
      write ~code:201 "/snapshots" (o [ ("reason", s "Before expansion pick") ])
    in
    let* _ =
      write ~code:409 "/expansion/picks"
        (o
           [
             ("playerSlug", first $ "slug");
             ( "team",
               s
                 (if equal (!state $ "onTheClock") (s "SEA") then "LVJ"
                  else "SEA") );
           ])
    in
    let* selected =
      write ~code:201 "/expansion/picks"
        (o [ ("playerSlug", first $ "slug"); ("team", !state $ "onTheClock") ])
    in
    state := selected $ "data";
    Expect.int ~what:"picks" 1 (length (!state $ "picks"));
    same ~what:"playerName" (first $ "name")
      (Api_json.first (!state $ "picks") $ "playerName");
    let* () = reject_ineligible (slug another) in
    let published () =
      let* feed = get "/transactions?kind=EXPANSION_SELECTION" in
      Lwt.return
        (find_opt (by "id" (selected $ "auditId")) (feed $ "transactions"))
    in
    let* announcement = published () in
    let announcement =
      match announcement with
      | Some a -> a
      | None -> Expect.fail "Expected the announcement"
    in
    same ~what:"teams"
      (strs (sorted [ str (first $ "team"); str (!state $ "firstTeam") ]))
      (announcement $ "teams");
    same ~what:"playerSlug" (first $ "slug") (announcement $ "playerSlug");
    let destination =
      Value.field (Option.get (roster_and_contract ())) "teamId"
    in
    database (fun db ->
        Seed.Sql.run db
          ~params:[ Value.field original_row "teamId"; vint (first $ "id") ]
          "UPDATE RosterSpot SET teamId=? WHERE playerId=?");
    let pick_undo ?code () =
      write ?code "/expansion/picks/undo"
        (o [ ("expectedPickId", Api_json.first (!state $ "picks") $ "id") ])
    in
    let* denied = pick_undo ~code:409 () in
    str_is ~what:"error code" "ROSTER_CHANGED" (error_code denied);
    let blocker =
      database (fun db ->
          Seed.Sql.run db
            ~params:[ destination; vint (first $ "id") ]
            "UPDATE RosterSpot SET teamId=? WHERE playerId=?";
          Database.one db
            ~params:[ Value.field original_row "teamId" ]
            "SELECT * FROM RosterSpot WHERE teamId=? AND rotationOrder IS NOT \
             NULL LIMIT 1")
    in
    let move_blocker order =
      database (fun db ->
          Seed.Sql.run db
            ~params:[ order; Value.field blocker "playerId" ]
            "UPDATE RosterSpot SET rotationOrder=? WHERE playerId=?";
          Expect.int ~what:"changes" 1 (Sqlite3.changes db))
    in
    move_blocker (Value.field original_row "rotationOrder");
    let* denied = pick_undo ~code:409 () in
    str_is ~what:"error code" "ROTATION_SLOT_OCCUPIED" (error_code denied);
    move_blocker (Value.field blocker "rotationOrder");
    let checkpoint_path = "/snapshots/" ^ num (checkpoint $ "auditId") in
    let* detail = admin checkpoint_path in
    let* rollback =
      write
        (checkpoint_path ^ "/rollback")
        (o
           [
             ("revision", detail $ "revision");
             ("confirmation", s "ROLLBACK");
             ("reason", s "Before expansion pick");
           ])
    in
    let* current = admin "/expansion" in
    Expect.int ~what:"picks" 0 (length (current $ "picks"));
    let* detail = admin checkpoint_path in
    ok "the pick is no longer affected"
      (not
         (exists (by "id" (selected $ "auditId")) (detail $ "affectedEntries")));
    let* rescue = admin ("/snapshots/" ^ num (rollback $ "auditId")) in
    ok "the pick is reactivated"
      (exists (by "id" (selected $ "auditId")) (rescue $ "reactivatedEntries"));
    let* _ = write ("/audit/" ^ num (rollback $ "auditId") ^ "/undo") empty in
    let* current = admin "/expansion" in
    Expect.int ~what:"picks" 1 (length (current $ "picks"));
    let* again = published () in
    same ~what:"announcement" announcement (Option.value again ~default:null);
    let* undone = pick_undo () in
    state := undone $ "data";
    Expect.int ~what:"picks" 0 (length (!state $ "picks"));
    row_option_equal ~what:"roster and contract" original
      (roster_and_contract ());
    same ~what:"onTheClock" (!state $ "firstTeam") (!state $ "onTheClock");
    let* gone = published () in
    ok "the announcement is withdrawn" (gone = None);
    Lwt.return_unit
  end
  else begin
    let* () =
      Lwt_list.iter_s
        (fun index ->
          let slug = slug (Api_json.first (!state $ "available")) in
          ok "an unprotected player" (not (List.mem slug !protected_players));
          let* selected =
            write ~code:201 "/expansion/picks"
              (o [ ("playerSlug", s slug); ("team", !state $ "onTheClock") ])
          in
          state := selected $ "data";
          let first_team = str (!state $ "firstTeam") in
          str_is ~what:"toTeam"
            (if index mod 2 = 0 then first_team
             else if first_team = "SEA" then "LVJ"
             else "SEA")
            (last (!state $ "picks") $ "toTeam");
          Lwt.return_unit)
        (List.init 24 Fun.id)
    in
    let state = !state in
    Expect.int ~what:"distinct fromTeams" 24
      (distinct (map (fun pick -> str (pick $ "fromTeam")) (state $ "picks")));
    Expect.int ~what:"SEA picks" 12
      (List.length (filter (by "toTeam" (s "SEA")) (state $ "picks")));
    same ~what:"onTheClock" null (state $ "onTheClock");
    ok "completedAt" (truthy (state $ "completedAt"));
    let audits () =
      database (fun db ->
          Value.int
            (Database.one db "SELECT COUNT(*) AS n FROM LeagueTransaction")
            "n")
    in
    let before = audits () in
    let* denied = advance ~code:409 "DRAFT" in
    str_is ~what:"error code" "INVALID_PHASE" (error_code denied);
    let* _ =
      write ~code:400 "/phase/advance"
        (o
           [
             ("confirmation", s "WRONG"); ("expectedPhase", s "EXPANSION_DRAFT");
           ])
    in
    let* status = get "/status" in
    str_is ~what:"phase" "EXPANSION_DRAFT" (status $ "phase");
    Expect.int ~what:"audits" before (audits ());
    let* advanced = advance "EXPANSION_DRAFT" in
    str_is ~what:"phase" "DRAFT" (advanced $ "data" $ "phase");
    Expect.int ~what:"audits" (before + 1) (audits ());
    Lwt.return_unit
  end

let draft_and_trades context =
  let api = context.api in
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api and advance = Api_http.advance api in
  let database use = Api_http.database api use in
  let selection (team, round, pick_number) =
    o [ ("team", s team); ("round", i round); ("pickNumber", i pick_number) ]
  in
  let expansion_picks =
    List.map selection
      [ ("SEA", 1, 16); ("LVJ", 1, 24); ("SEA", 2, 48); ("LVJ", 2, 56) ]
  in
  let body = o [ ("expansionPicks", l expansion_picks) ] in
  let* draft = admin "/draft" in
  let original =
    filter (fun p -> truthy (p $ "originalPickNumber")) (draft $ "picks")
    |> List.stable_sort (fun a b ->
        compare
          (float (a $ "originalPickNumber"))
          (float (b $ "originalPickNumber")))
    |> List.map (fun p -> p $ "id")
  in
  let legacy draft =
    l
      (List.map
         (fun p -> p $ "id")
         (filter
            (fun p -> not (List.mem (p $ "originalTeam") [ s "SEA"; s "LVJ" ]))
            (draft $ "picks")))
  in
  let* () =
    Lwt_list.iter_s
      (fun (picks, field) ->
        let* invalid =
          write ~code:400 ~meth:`PUT "/draft/order"
            (o [ ("expansionPicks", l picks) ])
        in
        str_is ~what:"field" field (error_field invalid);
        Lwt.return_unit)
      [
        ([], "expansionPicks");
        ( replace 1
            (set [ ("team", s "SEA") ] (List.nth expansion_picks 1))
            expansion_picks,
          "expansionPicks[1].team" );
        ( replace 1
            (set [ ("pickNumber", i 16) ] (List.nth expansion_picks 1))
            expansion_picks,
          "expansionPicks[1].pickNumber" );
      ]
  in
  let* ordered = write ~meth:`PUT "/draft/order" body in
  let board = ordered $ "data" in
  same ~what:"legacy order" (l original) (legacy board);
  let* _ = write ~code:409 ~meth:`PUT "/draft/order" body in
  let* audit = admin "/audit" in
  same ~what:"audit id" (ordered $ "auditId")
    (Api_json.first (audit $ "entries") $ "id");
  let* audit = admin "/audit" in
  same ~what:"hasSnapshot" (b true)
    (Api_json.first (audit $ "entries") $ "hasSnapshot");
  same ~what:"pick numbers"
    (ints (List.init 64 (fun n -> n + 1)))
    (l (map (fun pick -> pick $ "pickNumber") (board $ "picks")));
  let board_pick id = find ~what:"board pick" (by "id" id) (board $ "picks") in
  let first = board_pick (board $ "onTheClock") in
  let first_id = num (first $ "id") in
  let first_prospect = Api_json.first (board $ "prospects") $ "id" in
  str_is ~what:"status" "UNRESOLVED" (first $ "status");
  let* _ =
    write ~code:409
      ("/draft/picks/" ^ first_id ^ "/select")
      (o [ ("prospectId", first_prospect) ])
  in
  let* _ =
    write ~code:404 "/draft/picks/9999999/select"
      (o [ ("prospectId", first_prospect) ])
  in
  let* _ =
    write ~code:409
      ("/draft/picks/" ^ num (nth (board $ "picks") 1 $ "id") ^ "/select")
      (o [ ("prospectId", first_prospect) ])
  in
  let route = "/draft/picks/" ^ first_id in
  let adjudicate ?(code = 200) owner_team =
    write ~code ~meth:`PATCH route
      (o
         [
           ("expectedStatus", s "UNRESOLVED");
           ("ownerTeam", owner_team);
           ("status", s "AVAILABLE");
           ("reason", s "Protection conveyed");
         ])
  in
  let* invalid = adjudicate ~code:400 (s "XXX") in
  str_is ~what:"field" "ownerTeam" (error_field invalid);
  let raw_pick () =
    database (fun db ->
        Database.one db
          ~params:[ vint (first $ "id") ]
          "SELECT status,ownerTeamId,resolutionNotes,resolvedAt FROM DraftPick \
           WHERE id=?")
  in
  let original_pick = raw_pick () in
  let same_pick () =
    rows_equal ~what:"raw pick" [ original_pick ] [ raw_pick () ]
  in
  let stale_pass =
    o
      [
        ("expectedStatus", s "AVAILABLE");
        ("expectedOwnerTeam", s "BOS");
        ("status", s "FORFEITED");
        ("reason", s "Pass");
      ]
  in
  let* _ = write ~code:409 ~meth:`PATCH route stale_pass in
  let* award = adjudicate (s "BOS") in
  let* atl = get "/transactions?team=ATL" in
  let ruling = Api_json.first (atl $ "transactions") in
  same ~what:"ruling id" (award $ "auditId") (ruling $ "id");
  same ~what:"ruling teams" (strs [ "ATL"; "BOS" ]) (ruling $ "teams");
  Expect.matching ~what:"summary"
    (Expect.regexp "2026 ATL round 1 pick #1 awarded to BOS")
    (str (ruling $ "summary"));
  let* _ =
    write ~code:409 ~meth:`PATCH route
      (o
         [
           ("expectedStatus", s "UNRESOLVED");
           ("status", s "FORFEITED");
           ("reason", s "Stale ruling");
         ])
  in
  let* traded =
    write ~code:201 "/trades/approve"
      (o
         [
           ( "participants",
             l
               (List.map
                  (fun team -> o [ ("team", s team); ("signed", b true) ])
                  [ "BOS"; "LVJ" ]) );
           ( "assets",
             l
               [
                 o
                   [
                     ("fromTeam", s "BOS");
                     ("toTeam", s "LVJ");
                     ("pickId", first $ "id");
                   ];
               ] );
         ])
  in
  let* _ =
    write ~code:409 (route ^ "/select")
      (o [ ("expectedOwnerTeam", s "BOS"); ("prospectId", first_prospect) ])
  in
  let* _ = write ~code:409 ~meth:`PATCH route stale_pass in
  let undo entry =
    write ("/audit/" ^ num (entry $ "auditId") ^ "/undo") empty
  in
  let* _ = undo traded in
  let* _ = write "/draft/picks/undo" empty in
  same_pick ();
  let forfeit reason =
    write ~meth:`PATCH route
      (o
         [
           ("expectedStatus", s "UNRESOLVED");
           ("status", s "FORFEITED");
           ("reason", s reason);
         ])
  in
  let* _ = forfeit "Incorrect forfeit" in
  let* atl = get "/transactions?team=ATL" in
  Expect.matching ~what:"summary"
    (Expect.regexp "forfeited")
    (str (Api_json.first (atl $ "transactions") $ "summary"));
  let* _ = write "/draft/picks/undo" empty in
  same_pick ();
  let* _ = forfeit "Incorrect forfeit again" in
  let* _ = write "/draft/reset" (o [ ("confirmation", s "RESET") ]) in
  same_pick ();
  let* _ = adjudicate (first $ "originalTeam") in
  let reordered =
    o
      [
        ( "expansionPicks",
          l
            (List.map
               (fun selection ->
                 if
                   equal (selection $ "team") (s "SEA")
                   && equal (selection $ "round") (i 1)
                 then set [ ("pickNumber", i 1) ] selection
                 else selection)
               expansion_picks) );
      ]
  in
  let* reordered_board = write ~meth:`PUT "/draft/order" reordered in
  same ~what:"legacy order" (l original) (legacy (reordered_board $ "data"));
  let* _ = write "/draft/picks/undo" empty in
  same_pick ();
  let* draft = admin "/draft" in
  int_is ~what:"pickNumber" 2
    (find (by "id" (first $ "id")) (draft $ "picks") $ "pickNumber");
  let* _ = write ~meth:`PUT "/draft/order" body in
  let* _ = adjudicate (first $ "originalTeam") in
  let pick ?(code = 200) id prospect_id morale_boost =
    write ~code
      ("/draft/picks/" ^ num id ^ "/select")
      (o
         [
           ("prospectId", prospect_id);
           ("moraleBoost", b morale_boost);
           ("expectedOwnerTeam", board_pick id $ "ownerTeam");
         ])
  in
  let* invalid = pick ~code:400 (first $ "id") (i 9999999) false in
  str_is ~what:"field" "prospectId" (error_field invalid);
  let first_slug =
    str (Api_json.first (board $ "prospects") $ "player" $ "slug")
  in
  database (fun db ->
      Seed.Sql.run db ~params:[ Value.Text first_slug ]
        "UPDATE Player SET openingSalaryCost=4 WHERE slug=?");
  let* max =
    write ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("maxIndividualSalary", i 3);
           ("confirmation", s "CAPS");
           ("reason", s "Lower the rookie limit");
         ])
  in
  let* _ = pick ~code:409 (first $ "id") first_prospect true in
  let* _ = undo max in
  let* before_rookie_trade =
    write ~code:201 "/snapshots"
      (o [ ("reason", s "Before round-trip rookie trade") ])
  in
  let* _ = pick (first $ "id") first_prospect true in
  let original_team = str (first $ "originalTeam") in
  let recipient = if original_team = "SEA" then "LVJ" else "SEA" in
  let contract_path = "/players/" ^ first_slug ^ "/contract" in
  let* _ =
    write ~code:400 ~meth:`PATCH contract_path
      (o [ ("fromTeam", s original_team); ("reason", s "Reason alone") ])
  in
  let* _ =
    write ~code:409 ~meth:`PATCH contract_path
      (o
         [
           ("fromTeam", s original_team);
           ("salaryCost", i 4);
           ("reason", s "No change");
         ])
  in
  let signed_by teams =
    l (List.map (fun team -> o [ ("team", s team); ("signed", b true) ]) teams)
  in
  let rookie_deal =
    o
      [
        ("participants", signed_by [ original_team; recipient ]);
        ( "assets",
          l
            [
              o
                [
                  ("playerSlug", s first_slug);
                  ("fromTeam", s original_team);
                  ("toTeam", s recipient);
                ];
            ] );
      ]
  in
  let* pending = write ~code:201 "/trades" rookie_deal in
  let pending = pending $ "data" in
  let* () =
    Lwt_list.iter_s
      (fun (route, body) ->
        let* blocked = write ~code:409 route body in
        same ~what:"tradeId" (pending $ "id")
          (blocked $ "error" $ "details" $ "tradeId");
        Lwt.return_unit)
      [
        ("/draft/picks/undo", empty);
        ("/draft/reset", o [ ("confirmation", s "RESET") ]);
      ]
  in
  let* _ =
    write
      ("/trades/" ^ num (pending $ "id") ^ "/reject")
      (o [ ("reason", s "Unblock draft") ])
  in
  let* _ = write "/draft/picks/undo" empty in
  let* _ = pick (first $ "id") first_prospect true in
  let* moved_rookie = write ~code:201 "/trades/approve" rookie_deal in
  let* _ =
    write
      ("/trades/" ^ num (moved_rookie $ "data" $ "id") ^ "/revert")
      (o [ ("reason", s "Restore drafted player") ])
  in
  let* undone = write "/draft/picks/undo" empty in
  same ~what:"onTheClock" (first $ "id") (undone $ "data" $ "onTheClock");
  let rollback_to snapshot reason =
    let snapshot_path = "/snapshots/" ^ num (snapshot $ "auditId") in
    let* detail = admin snapshot_path in
    write
      (snapshot_path ^ "/rollback")
      (o
         [
           ("revision", detail $ "revision");
           ("confirmation", s "ROLLBACK");
           ("reason", s reason);
         ])
  in
  let* _ =
    rollback_to before_rookie_trade "Isolate draft and trade regression setup"
  in
  let* selected = pick (first $ "id") first_prospect true in
  let* before_amendment =
    write ~code:201 "/snapshots" (o [ ("reason", s "Before rookie extension") ])
  in
  let* _ =
    write ~meth:`PATCH contract_path
      (o
         [
           ("fromTeam", s original_team);
           ("status", s "EXPIRING");
           ("endSeasonYear", i 2027);
           ("reason", s "Extend rookie");
         ])
  in
  let* _ = write ~code:409 "/draft/picks/undo" empty in
  let* _ = write ~code:409 "/draft/reset" (o [ ("confirmation", s "RESET") ]) in
  let* player = get ("/players/" ^ first_slug) in
  int_is ~what:"endSeasonYear" 2027 (player $ "contract" $ "endSeasonYear");
  let* _ = rollback_to before_amendment "Rehearse before amendment" in
  database (fun db ->
      Seed.Sql.run db ~params:[ Value.Text first_slug ]
        "UPDATE Player SET openingSalaryCost=1 WHERE slug=?");
  same ~what:"moraleBoost" (b true)
    (find (by "id" (first $ "id")) (selected $ "data" $ "picks") $ "moraleBoost");
  let* public_draft = get "/draft" in
  same ~what:"playerName"
    (Api_json.first (board $ "prospects") $ "player" $ "name")
    (find (by "id" (first $ "id")) (public_draft $ "picks") $ "playerName");
  let* selections = get "/transactions?kind=DRAFT_SELECTION" in
  let announcement =
    find (by "id" (selected $ "auditId")) (selections $ "transactions")
  in
  str_is ~what:"summary"
    (original_team ^ " drafted Rehearsal Prospect Jr.")
    (announcement $ "summary");
  let* undone = write "/draft/picks/undo" empty in
  same ~what:"onTheClock" (first $ "id") (undone $ "data" $ "onTheClock");
  let* selections = get "/transactions?kind=DRAFT_SELECTION" in
  ok "the selection is withdrawn"
    (not
       (exists (by "id" (selected $ "auditId")) (selections $ "transactions")));
  let* before_reset = pick (first $ "id") first_prospect true in
  let second = nth (board $ "picks") 1 in
  let* _ =
    write ~meth:`PATCH
      ("/draft/picks/" ^ num (second $ "id"))
      (o
         [
           ("status", s "FORFEITED");
           ("expectedStatus", s "AVAILABLE");
           ("expectedOwnerTeam", second $ "ownerTeam");
           ("reason", s "Pass");
         ])
  in
  let third = nth (board $ "picks") 2 in
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (third $ "id") ]
        "UPDATE DraftPick SET status='UNRESOLVED',protectionNotes='Fixture' \
         WHERE id=?");
  let* _ =
    write ~meth:`PATCH
      ("/draft/picks/" ^ num (third $ "id"))
      (o
         [
           ("status", s "FORFEITED");
           ("expectedStatus", s "UNRESOLVED");
           ("reason", s "Forfeit");
         ])
  in
  let* reset = write "/draft/reset" (o [ ("confirmation", s "RESET") ]) in
  let* resets = admin "/audit?kind=DRAFT_RESET" in
  let history = Api_json.first (resets $ "entries") in
  same ~what:"before statuses"
    (strs [ "USED"; "FORFEITED"; "FORFEITED" ])
    (l (map (fun p -> p $ "status") (history $ "before")));
  same ~what:"after statuses"
    (strs [ "AVAILABLE"; "AVAILABLE"; "UNRESOLVED" ])
    (l (map (fun p -> p $ "status") (history $ "after")));
  let* () =
    Lwt_list.iter_s
      (fun p ->
        let* feed = get ("/transactions?team=" ^ str (p $ "ownerTeam")) in
        same ~what:"latest transaction" (reset $ "auditId")
          (Api_json.first (feed $ "transactions") $ "id");
        Lwt.return_unit)
      [ first; second; third ]
  in
  let* _ =
    write ~meth:`PATCH
      ("/draft/picks/" ^ num (third $ "id"))
      (o
         [
           ("status", s "AVAILABLE");
           ("expectedStatus", s "UNRESOLVED");
           ("ownerTeam", third $ "ownerTeam");
           ("reason", s "Restore");
         ])
  in
  let* selections = get "/transactions?kind=DRAFT_SELECTION" in
  ok "the reset selection is withdrawn"
    (not
       (exists
          (by "id" (before_reset $ "auditId"))
          (selections $ "transactions")));
  let pass ?(code = 200) id =
    write ~code ~meth:`PATCH
      ("/draft/picks/" ^ num id)
      (o
         [
           ("status", s "FORFEITED");
           ("expectedStatus", s "AVAILABLE");
           ("expectedOwnerTeam", board_pick id $ "ownerTeam");
           ("reason", s "The GM passed.");
         ])
  in
  let* _ = pass ~code:409 (nth (board $ "picks") 1 $ "id") in
  let* passed = pass (first $ "id") in
  str_is ~what:"status" "FORFEITED" (passed $ "data" $ "status");
  let* undone = write "/draft/picks/undo" empty in
  same ~what:"onTheClock" (first $ "id") (undone $ "data" $ "onTheClock");
  let* picked = pick (first $ "id") first_prospect true in
  let* state =
    Lwt_list.fold_left_s
      (fun state index ->
        let on_clock =
          find (by "id" (state $ "onTheClock")) (state $ "picks")
        in
        int_is ~what:"pickNumber" index (on_clock $ "pickNumber");
        let* picked =
          pick (on_clock $ "id")
            (Api_json.first (state $ "prospects") $ "id")
            false
        in
        Lwt.return (picked $ "data"))
      (picked $ "data")
      (List.init 62 (fun n -> n + 2))
  in
  let final_pick = find (by "id" (state $ "onTheClock")) (state $ "picks") in
  int_is ~what:"final pickNumber" 64 (final_pick $ "pickNumber");
  let* _ = pass (final_pick $ "id") in
  let* state = admin "/draft" in
  same ~what:"onTheClock" null (state $ "onTheClock");
  Expect.int ~what:"used picks" 63
    (List.length (filter (by "status" (s "USED")) (state $ "picks")));
  Expect.int ~what:"forfeited picks" 1
    (List.length (filter (by "status" (s "FORFEITED")) (state $ "picks")));
  let* blocked = advance ~code:409 "DRAFT" in
  ok "teams block the draft"
    (length (blocked $ "error" $ "details" $ "teams") > 0);

  let* all_teams = get "/teams" in
  let* () =
    Lwt_list.iter_s
      (fun team ->
        let abbreviation = str (team $ "abbreviation") in
        let* view = get ("/teams/" ^ abbreviation) in
        Lwt_list.iter_s
          (fun player ->
            Lwt.map ignore
              (write
                 ("/players/" ^ slug player ^ "/release")
                 (o
                    [
                      ("fromTeam", s abbreviation);
                      ("reason", s "Set the opening roster");
                    ])))
          (drop 14 (list (view $ "roster"))))
      (list (all_teams $ "teams"))
  in
  let first_player team =
    let* view = get ("/teams/" ^ team) in
    Lwt.return (Api_json.first (view $ "roster"))
  in
  let* bos = first_player "BOS" in
  let* lal = first_player "LAL" in
  let* nyk = first_player "NYK" in
  let correction =
    o
      [
        ("playerSlug", lal $ "slug");
        ("fromTeam", s "LAL");
        ("reason", s "Fixture roster correction");
      ]
  in
  let* invalid = write ~code:400 ~meth:`PATCH "/teams/LAL/roster" correction in
  str_is ~what:"field" "fromTeam" (error_field invalid);
  let* _ = write ~meth:`PATCH "/teams/BOS/roster" correction in
  let* () =
    Lwt_list.iter_s
      (fun operation ->
        let contract = operation = "contract" in
        let* stale =
          write ~code:409
            ~meth:(if contract then `PATCH else `POST)
            ("/players/" ^ slug lal ^ "/" ^ operation)
            (o
               ([ ("fromTeam", s "LAL"); ("reason", s "Stale roster") ]
               @ if contract then [ ("salaryCost", i 2) ] else []))
        in
        str_is ~what:"field" "fromTeam" (error_field stale);
        Lwt.return_unit)
      [ "release"; "contract" ]
  in
  let* edits = admin "/audit?kind=ROSTER_EDIT" in
  let edit = Api_json.first (edits $ "entries") in
  let* lal_team = get "/teams/LAL" in
  same ~what:"before roster spot"
    (o
       [
         ("teamId", lal_team $ "team" $ "id");
         ("rotationOrder", i 1);
         ("isStarter", b true);
         ("targetMinutes", i 30);
       ])
    (edit $ "before" $ "rosterSpot");
  let* bos_team = get "/teams/BOS" in
  same ~what:"after roster spot"
    (o
       [
         ("teamId", bos_team $ "team" $ "id");
         ("rotationOrder", null);
         ("isStarter", b false);
         ("targetMinutes", null);
       ])
    (edit $ "after" $ "rosterSpot");
  let* _ =
    write ~code:409 ~meth:`PATCH "/teams/BOS/roster"
      (o
         [
           ("playerSlug", lal $ "slug");
           ("fromTeam", s "LAL");
           ("reason", s "Stale source roster");
         ])
  in
  let* _ =
    write ~meth:`PATCH "/teams/LAL/roster"
      (o
         [
           ("playerSlug", lal $ "slug");
           ("fromTeam", s "BOS");
           ("reason", s "Restore the assignment");
         ])
  in
  let* player = get ("/players/" ^ slug lal) in
  str_is ~what:"team" "LAL" (player $ "player" $ "team");
  let tradable = tradable_of context in
  let opposite = if tradable.abbreviation = "LAL" then "BOS" else "LAL" in
  let* owner = get ("/teams/" ^ tradable.abbreviation) in
  let trade_pick = find (by "id" (i tradable.pick_id)) (owner $ "picks") in
  let player_asset from_team to_team player =
    o
      [
        ("fromTeam", s from_team);
        ("toTeam", s to_team);
        ("playerSlug", player $ "slug");
      ]
  in
  let assets =
    [
      player_asset "BOS" "LAL" bos;
      player_asset "LAL" "NYK" lal;
      player_asset "NYK" "BOS" nyk;
      o
        [
          ("fromTeam", s tradable.abbreviation);
          ("toTeam", s opposite);
          ("pickId", i tradable.pick_id);
        ];
    ]
  in
  let participants =
    [
      o [ ("team", s "BOS"); ("signed", b true) ];
      o [ ("team", s "LAL"); ("signed", b false) ];
      o [ ("team", s "NYK"); ("signed", b true) ];
    ]
  in
  let proposal =
    o
      [
        ("participants", l participants);
        ("assets", l assets);
        ("notes", s "Fixture three-team trade");
      ]
  in
  let with_assets assets value = set [ ("assets", l assets) ] value in
  let* preview = write "/trades/validate" proposal in
  same ~what:"valid" (b false) (preview $ "valid");
  same ~what:"overridable" (b false)
    (find (by "code" (s "MISSING_SIGNATURE")) (preview $ "issues")
    $ "overridable");
  let* invalid_asset =
    write ~code:400 "/trades/validate"
      (with_assets
         (set [ ("playerSlug", b true) ] (List.hd assets) :: List.tl assets)
         proposal)
  in
  str_is ~what:"field" "assets[0].playerSlug" (error_field invalid_asset);
  let* stale =
    write "/trades/validate"
      (with_assets
         (set [ ("playerSlug", lal $ "slug") ] (List.hd assets) :: drop 2 assets)
         proposal)
  in
  ok "the unavailable asset names the player"
    (String.starts_with
       ~prefix:(str (lal $ "name"))
       (str
          (find (by "code" (s "ASSET_UNAVAILABLE")) (stale $ "issues")
          $ "message")));
  let* unknown =
    write ~code:400 "/trades/validate"
      (with_assets
         (set [ ("playerSlug", s "unknown-player") ] (List.hd assets)
         :: List.tl assets)
         proposal)
  in
  str_is ~what:"field" "assets[0].playerSlug" (error_field unknown);
  let* _ =
    write ~code:409 "/trades/approve"
      (set [ ("overrideReason", s "A signature is still required.") ] proposal)
  in
  let* trades = admin "/trades" in
  same ~what:"trades" (l []) (trades $ "trades");
  let signed_participants =
    List.map (set [ ("signed", b true) ]) participants
  in
  let signed = set [ ("participants", l signed_participants) ] proposal in
  let* chi = get "/teams/CHI" in
  let fourth = Api_json.first (chi $ "roster") in
  let four =
    o
      [
        ( "participants",
          l
            (signed_participants
            @ [ o [ ("team", s "CHI"); ("signed", b true) ] ]) );
        ( "assets",
          l
            (take 2 assets
            @ [
                set [ ("toTeam", s "CHI") ] (List.nth assets 2);
                o
                  [
                    ("fromTeam", s "CHI");
                    ("toTeam", s "BOS");
                    ("playerSlug", fourth $ "slug");
                  ];
              ]) );
      ]
  in
  let snapshot () =
    database (fun db ->
        List.map
          (fun table ->
            Database.query db (sprintf "SELECT * FROM %s ORDER BY 1" table))
          [ "Trade"; "RosterSpot"; "DraftPick"; "LeagueTransaction" ])
  in
  let baseline = snapshot () in
  let* () =
    Lwt_list.iter_s
      (fun (bad, is_four) ->
        Lwt_list.iter_s
          (fun route ->
            let* invalid = write ~code:400 route bad in
            str_is ~what:"error code" "INVALID_REQUEST" (error_code invalid);
            if is_four then
              str_is ~what:"field" "participants" (error_field invalid);
            Lwt.return_unit)
          [ "/trades/validate"; "/trades/approve" ])
      [
        (four, true);
        ( set
            [
              ( "participants",
                l (replace 2 (List.hd signed_participants) signed_participants)
              );
            ]
            signed,
          false );
        (with_assets (assets @ [ List.hd assets ]) signed, false);
      ]
  in
  List.iter2
    (fun expected actual -> rows_equal ~what:"unchanged tables" expected actual)
    baseline (snapshot ());
  let* pending_before = admin "/audit?kind=TRADE_PENDING" in
  let pending_before = pending_before $ "entries" in
  let* direct = write ~code:201 "/trades/approve" signed in
  same ~what:"undoable" (b true) (direct $ "undoable");
  same ~what:"playerName" (bos $ "name")
    (Api_json.first (direct $ "data" $ "checklist") $ "playerName");
  let* pending_after = admin "/audit?kind=TRADE_PENDING" in
  same ~what:"pending audit" pending_before (pending_after $ "entries");
  let team_of player =
    let* view = get ("/players/" ^ slug player) in
    Lwt.return (view $ "player" $ "team")
  in
  let* team = team_of bos in
  str_is ~what:"team" "LAL" team;
  let* _ = undo direct in
  let* team = team_of bos in
  str_is ~what:"team" "BOS" team;
  let* trades = admin "/trades" in
  same ~what:"trades" (l []) (trades $ "trades");
  let* trade = write ~code:201 "/trades" proposal in
  let trade = trade $ "data" in
  let trade_path = "/trades/" ^ num (trade $ "id") in
  let* view = admin trade_path in
  str_is ~what:"status" "PENDING" (view $ "status");
  let* pending_now = admin "/audit?kind=TRADE_PENDING" in
  ok "a pending audit entry"
    (length (pending_now $ "entries") > length pending_before);
  let* _ =
    write ~code:409 (trade_path ^ "/approve")
      (o [ ("overrideReason", s "The signature is still required.") ])
  in
  let asset_state () =
    database (fun db ->
        ( List.map
            (fun player ->
              Seed.Sql.query_one db
                ~params:[ vtext (player $ "slug") ]
                "SELECT r.* FROM RosterSpot r JOIN Player p ON p.id=r.playerId \
                 WHERE p.slug=?")
            [ bos; lal; nyk ],
          Value.field
            (Database.one db
               ~params:[ Value.Int tradable.pick_id ]
               "SELECT ownerTeamId FROM DraftPick WHERE id=?")
            "ownerTeamId" ))
  in
  let same_assets ?(what = "asset state") (players, pick) (players', pick') =
    List.iter2 (row_option_equal ~what) players players';
    ok what (pick = pick')
  in
  let original_assets = asset_state () in
  let signatures = o [ ("signatures", strs [ "BOS"; "LAL"; "NYK" ]) ] in
  let* transfer =
    write ~code:201 "/trades/approve"
      (o
         [
           ("participants", l (take 2 signed_participants));
           ("assets", l [ List.nth assets 3 ]);
         ])
  in
  let interim = asset_state () in
  let* blocked_deal = write ~code:409 (trade_path ^ "/approve") signatures in
  str_is ~what:"error code" "TRADE_INVALID" (error_code blocked_deal);
  ok "an unavailable asset"
    (exists
       (by "code" (s "ASSET_UNAVAILABLE"))
       (blocked_deal $ "error" $ "details" $ "issues"));
  same_assets interim (asset_state ());
  let* view = admin trade_path in
  str_is ~what:"status" "PENDING" (view $ "status");
  let* _ = undo transfer in
  let* first_approval = write (trade_path ^ "/approve") signatures in
  same ~what:"undoable" (b true) (first_approval $ "undoable");
  let* _ = undo first_approval in
  let* view = admin trade_path in
  str_is ~what:"status" "PENDING" (view $ "status");
  let* approval = write (trade_path ^ "/approve") signatures in
  let expected =
    l
      (List.mapi
         (fun index asset ->
           if has "playerSlug" asset then
             set
               [ ("playerName", List.nth [ bos; lal; nyk ] index $ "name") ]
               asset
           else
             set
               [
                 ("year", i tradable.year);
                 ("round", i tradable.round);
                 ("originalTeam", s tradable.original_team);
                 ("pickNumber", trade_pick $ "pickNumber");
                 ("protectionNotes", trade_pick $ "protectionNotes");
                 ("resolutionNotes", trade_pick $ "resolutionNotes");
               ]
               asset)
         assets)
  in
  same ~what:"checklist" expected (approval $ "data" $ "checklist");
  same ~what:"assets" expected (approval $ "data" $ "assets");
  let moved = asset_state () in
  let team_id row = Value.field (Option.get row) "teamId" in
  let moved_players, moved_pick = moved
  and original_players, _ = original_assets in
  ok "players rotated teams"
    (List.map team_id moved_players
    = List.map team_id
        [
          List.nth original_players 1;
          List.nth original_players 2;
          List.nth original_players 0;
        ]);
  let* opposite_team = get ("/teams/" ^ opposite) in
  same ~what:"pick owner"
    (opposite_team $ "team" $ "id")
    (json_of_value moved_pick);
  ok "moved players have no rotation"
    (List.for_all
       (fun row ->
         let row = Option.get row in
         Value.field row "rotationOrder" = Value.Null
         && Value.field row "targetMinutes" = Value.Null
         && Value.field row "isStarter" = Value.Int 0)
       moved_players);
  let bos_spot = Option.get (List.hd original_players) in
  let blocker =
    database (fun db ->
        Database.one db
          ~params:[ Value.field bos_spot "teamId" ]
          {|SELECT playerId,rotationOrder FROM RosterSpot WHERE teamId=? AND rotationOrder IS NOT NULL
            ORDER BY rotationOrder DESC LIMIT 1|})
  in
  let set_rotation order =
    database (fun db ->
        Seed.Sql.run db
          ~params:[ order; Value.field blocker "playerId" ]
          "UPDATE RosterSpot SET rotationOrder=? WHERE playerId=?")
  in
  set_rotation (Value.field bos_spot "rotationOrder");
  let revert ?code reason =
    write ?code (trade_path ^ "/revert") (o [ ("reason", s reason) ])
  in
  let* occupied = revert ~code:409 "Occupied original slot" in
  str_is ~what:"error code" "ROTATION_SLOT_OCCUPIED" (error_code occupied);
  same_assets moved (asset_state ());
  set_rotation (Value.field blocker "rotationOrder");
  let* after_trade = get "/teams/BOS" in
  let rotation =
    map
      (fun player ->
        o
          [
            ("playerSlug", player $ "slug");
            ("rotationOrder", player $ "rotationOrder");
            ("isStarter", player $ "isStarter");
            ("targetMinutes", player $ "targetMinutes");
          ])
      (after_trade $ "roster")
  in
  let bench =
    let rec search index = function
      | [] -> -1
      | spot :: rest ->
          if
            (not (truthy (spot $ "isStarter")))
            && not (equal (spot $ "playerSlug") (nyk $ "slug"))
          then index
          else search (index + 1) rest
    in
    search 0 rotation
  in
  let extra_starter =
    List.mapi
      (fun index spot ->
        if index = bench then set [ ("isStarter", b true) ] spot else spot)
      rotation
  in
  Expect.int ~what:"starters" 5
    (List.length
       (List.filter (fun spot -> truthy (spot $ "isStarter")) extra_starter));
  let set_bos_rotation players =
    Lwt.map ignore
      (write ~meth:`PUT "/teams/BOS/rotation" (o [ ("players", l players) ]))
  in
  let* () = set_bos_rotation extra_starter in
  let* limit = revert ~code:409 "Sixth starter" in
  str_is ~what:"error code" "ROTATION_LIMIT" (error_code limit);
  same_assets moved (asset_state ());
  let all_minutes =
    List.mapi
      (fun index spot ->
        set [ ("targetMinutes", if index < 5 then i 48 else null) ] spot)
      rotation
  in
  let has_restored_minutes =
    match Value.field bos_spot "targetMinutes" with
    | Value.Int minutes -> minutes > 0
    | Value.Float minutes -> minutes > 0.
    | _ -> false
  in
  ok "restored minutes" has_restored_minutes;
  let* () = set_bos_rotation all_minutes in
  let* limit = revert ~code:409 "Too many minutes" in
  str_is ~what:"error code" "ROTATION_LIMIT" (error_code limit);
  let* () = set_bos_rotation rotation in
  let* team = team_of bos in
  str_is ~what:"team" "LAL" team;
  let* team = team_of lal in
  str_is ~what:"team" "NYK" team;
  let* team = team_of nyk in
  str_is ~what:"team" "BOS" team;
  let* feed = get "/transactions?team=LAL&kind=TRADE_APPROVED" in
  ok "the approval is published"
    (exists (by "id" (approval $ "auditId")) (feed $ "transactions"));
  let* _ = revert "Fixture revert" in
  let* team = team_of bos in
  str_is ~what:"team" "BOS" team;
  same_assets original_assets (asset_state ());
  let* feed = get "/transactions?kind=TRADE_APPROVED" in
  same ~what:"approved trades" (l []) (feed $ "transactions");
  let* rejected = write ~code:201 "/trades" proposal in
  let* rejection =
    write
      ("/trades/" ^ num (rejected $ "data" $ "id") ^ "/reject")
      (o [ ("reason", s "Fixture rejection") ])
  in
  str_is ~what:"status" "REJECTED" (rejection $ "data" $ "status");
  let* rejections = admin "/audit?kind=TRADE_REJECTED" in
  ok "a rejection audit entry" (length (rejections $ "entries") > 0);
  Lwt.return proposal

let real_limits api =
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api in
  let* full = get "/teams/BOS" in
  let* _ =
    Lwt_list.fold_left_s
      (fun payroll player ->
        if payroll = 45 then Lwt.return payroll
        else
          let salary = int (player $ "salaryCost") in
          let new_cost = min 4 (salary + 45 - payroll) in
          if new_cost = salary then Lwt.return payroll
          else
            let* _ =
              write ~meth:`PATCH
                ("/players/" ^ slug player ^ "/contract")
                (o
                   [
                     ("fromTeam", s "BOS");
                     ("salaryCost", i new_cost);
                     ("reason", s "Set a payroll at the seeded cap");
                   ])
            in
            Lwt.return (payroll + new_cost - salary))
      (int (full $ "cap" $ "used"))
      (list (full $ "roster"))
  in
  let* bos_team = get "/teams/BOS" in
  int_is ~what:"cap used" 45 (bos_team $ "cap" $ "used");
  let* lal = get "/teams/LAL" in
  let lal = lal $ "roster" in
  let* bos = get "/teams/BOS" in
  let bos = list (bos $ "roster") in
  let participants =
    l
      [
        o [ ("team", s "BOS"); ("signed", b true) ];
        o [ ("team", s "LAL"); ("signed", b true) ];
      ]
  in
  let incoming_asset =
    o
      [
        ("fromTeam", s "LAL");
        ("toTeam", s "BOS");
        ("playerSlug", last lal $ "slug");
      ]
  in
  let incoming =
    o [ ("participants", participants); ("assets", l [ incoming_asset ]) ]
  in
  let* preview = write "/trades/validate" incoming in
  same ~what:"overridable" (b true)
    (find (by "code" (s "CAP_EXCEEDED")) (preview $ "issues") $ "overridable");
  let* pending = write ~code:201 "/trades" incoming in
  let pending_path = "/trades/" ^ num (pending $ "data" $ "id") in
  let* _ = write ~code:409 (pending_path ^ "/approve") empty in
  let* _ =
    write ~code:400
      (pending_path ^ "/approve")
      (o [ ("overrideReason", s "   ") ])
  in
  let reason = "The League Office approved the one-player cap exception." in
  let* override =
    write (pending_path ^ "/approve") (o [ ("overrideReason", s reason) ])
  in
  str_is ~what:"decisionNotes" reason (override $ "data" $ "decisionNotes");
  let* feed = get "/transactions?kind=TRADE_APPROVED" in
  ok "the override reason is published"
    (exists
       (fun entry ->
         equal (entry $ "id") (override $ "auditId")
         && contains (str (entry $ "summary")) reason)
       (feed $ "transactions"));
  let* approvals = admin "/audit?kind=TRADE_APPROVED" in
  str_is ~what:"decisionNotes" reason
    (find (by "id" (override $ "auditId")) (approvals $ "entries")
    $ "after" $ "decisionNotes");
  let* roster_trade =
    write "/trades/validate"
      (set
         [
           ( "assets",
             l
               [
                 set
                   [ ("playerSlug", Api_json.first lal $ "slug") ]
                   incoming_asset;
               ] );
         ]
         incoming)
  in
  same ~what:"overridable" (b true)
    (find (by "code" (s "ROSTER_LIMIT")) (roster_trade $ "issues")
    $ "overridable");
  let* _ =
    write (pending_path ^ "/revert")
      (o [ ("reason", s "Restore the test rosters") ])
  in

  let outgoing =
    List.fold_left
      (fun a b ->
        if float (a $ "salaryCost") <= float (b $ "salaryCost") then a else b)
      (List.hd bos) (List.tl bos)
  in
  let* over_cap =
    write ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("salaryCap", i (44 - int (outgoing $ "salaryCost")));
           ("confirmation", s "CAPS");
           ("reason", s "Exercise a cap reduction");
         ])
  in
  let* shedding =
    write "/trades/validate"
      (o
         [
           ("participants", participants);
           ( "assets",
             l
               [
                 o
                   [
                     ("fromTeam", s "BOS");
                     ("toTeam", s "LAL");
                     ("playerSlug", outgoing $ "slug");
                   ];
               ] );
         ])
  in
  ok "BOS remains over the reduced cap"
    (float (find (by "team" (s "BOS")) (shedding $ "teams") $ "capAfter")
    > float (over_cap $ "data" $ "salaryCap"));
  ok "shedding salary is allowed over the cap"
    (not
       (exists
          (fun issue ->
            equal (issue $ "team") (s "BOS")
            && equal (issue $ "code") (s "CAP_EXCEEDED"))
          (shedding $ "issues")));
  let undo entry =
    write ("/audit/" ^ num (entry $ "auditId") ^ "/undo") empty
  in
  let* _ = undo over_cap in
  let* max =
    write ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("maxIndividualSalary", i 3);
           ("confirmation", s "CAPS");
           ("reason", s "Exercise the individual limit");
         ])
  in
  let expensive = List.find (fun p -> equal (p $ "salaryCost") (i 4)) bos in
  let too_expensive =
    o
      [
        ("participants", participants);
        ( "assets",
          l
            [
              o
                [
                  ("fromTeam", s "BOS");
                  ("toTeam", s "LAL");
                  ("playerSlug", expensive $ "slug");
                ];
            ] );
      ]
  in
  let* max_salary = write "/trades/validate" too_expensive in
  let* denied =
    write ~code:409 "/trades/approve"
      (set [ ("overrideReason", s "Cap override") ] too_expensive)
  in
  ok "a MAX_SALARY issue"
    (exists
       (by "code" (s "MAX_SALARY"))
       (denied $ "error" $ "details" $ "issues"));
  let* player = get ("/players/" ^ slug expensive) in
  str_is ~what:"team" "BOS" (player $ "player" $ "team");
  same ~what:"overridable" (b false)
    (find (by "code" (s "MAX_SALARY")) (max_salary $ "issues") $ "overridable");
  let* _ = undo max in
  Lwt.return_unit

let edit_teams api =
  let get = Api_http.get api and write = Api_http.write api in
  let database use = Api_http.database api use in
  let* lal = get "/teams/LAL" in
  let roster = list (lal $ "roster") in
  let rotation =
    List.mapi
      (fun index p ->
        let order, minutes =
          match index with
          | 0 -> (2, i 30)
          | 1 -> (1, i 37)
          | _ -> (index + 1, if index < 5 then i 30 else null)
        in
        o
          [
            ("playerSlug", p $ "slug");
            ("rotationOrder", i order);
            ("isStarter", b (index < 5));
            ("targetMinutes", minutes);
          ])
      roster
  in
  let* updated =
    write ~meth:`PUT "/teams/LAL/rotation" (o [ ("players", l rotation) ])
  in
  int_is ~what:"targetMinutes" 37
    (Api_json.first (updated $ "data") $ "targetMinutes");
  same ~what:"slug"
    (List.nth roster 1 $ "slug")
    (Api_json.first (updated $ "data") $ "slug");
  let* lal = get "/teams/LAL" in
  same ~what:"roster" (updated $ "data") (lal $ "roster");
  let first = List.hd roster in
  let set_start year =
    database (fun db ->
        Seed.Sql.run db
          ~params:[ Value.Int year; vtext (first $ "slug") ]
          "UPDATE PlayerContract SET startSeasonYear=? WHERE playerId=(SELECT \
           id FROM Player WHERE slug=?)")
  in
  set_start 2028;
  let contract_path = "/players/" ^ slug first ^ "/contract" in
  let* before_start =
    write ~code:400 ~meth:`PATCH contract_path
      (o
         [
           ("fromTeam", s "LAL");
           ("endSeasonYear", i 2027);
           ("reason", s "Before contract starts");
         ])
  in
  str_is ~what:"field" "endSeasonYear" (error_field before_start);
  set_start 2026;
  let* amended =
    write ~meth:`PATCH contract_path
      (o
         [
           ("fromTeam", s "LAL");
           ("status", s "EXPIRING");
           ("endSeasonYear", i 2026);
           ("reason", s "Fixture contract renewal");
         ])
  in
  int_is ~what:"endSeasonYear" 2026 (amended $ "data" $ "endSeasonYear");
  let tactics =
    o
      [
        ("pace", i 1);
        ("threePointEmphasis", i 2);
        ("defensiveFocus", s "PERIMETER");
        ("loadManagement", i 1);
        ("developmentPlan", s "SHOOTING");
        ("notes", s "Shoot more");
      ]
  in
  let* saved = write ~meth:`PUT "/teams/LAL/tactics" tactics in
  same ~what:"tactics" tactics (saved $ "data");
  let* staff =
    write ~meth:`PUT "/teams/LAL/staff/HEAD_COACH"
      (o
         [
           ("name", s "Fixture Coach");
           ("quality", i 7);
           ("plan", s "Bench minutes");
         ])
  in
  int_is ~what:"quality" 7 (staff $ "data" $ "quality");
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (first $ "id") ]
        {|INSERT INTO FreeAgent(seasonId,playerId,status)
            SELECT currentSeasonId,?,'SIGNED' FROM LeagueSettings WHERE id=1|});
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (first $ "id") ]
        {|INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost,status)
            SELECT f.id,r.teamId,1,c.salaryCost,'APPROVED' FROM FreeAgent f
            JOIN RosterSpot r ON r.playerId=f.playerId JOIN PlayerContract c ON c.playerId=f.playerId
            WHERE f.playerId=?|});
  Lwt.return (slug first)

let free_agency api =
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api in
  let database use = Api_http.database api use in
  let slug_c = List.nth Fixture.fixture_players 2 in
  let* listed =
    write ~code:201 "/free-agents"
      (o [ ("playerSlug", s slug_c); ("allowedTeams", strs [ "SEA"; "LVJ" ]) ])
  in
  let listed = listed $ "data" in
  let route = "/free-agents/" ^ num (listed $ "id") in
  let listing () =
    let* agents = admin "/free-agents" in
    Lwt.return (find (by "id" (listed $ "id")) (agents $ "freeAgents"))
  in
  let note = "Private negotiation" in
  let offer ?(round = 1) team salary_cost code =
    write ~code (route ^ "/bids")
      (o
         [
           ("team", s team);
           ("salaryCost", i salary_cost);
           ("notes", s note);
           ("expectedBidRound", i round);
         ])
  in
  let* _ = offer "BOS" 2 409 in
  let* _ = offer "SEA" 9 400 in
  let* first = offer "SEA" 1 201 in
  int_is ~what:"capRoomAfter" 44 (first $ "data" $ "capRoomAfter");
  let* denied = offer "SEA" 3 409 in
  str_is ~what:"error code" "BID_UNAVAILABLE" (error_code denied);
  let* tie = offer "LVJ" 1 201 in
  let* _ = offer "SEA" 3 409 in
  let* _ = write ("/audit/" ^ num (tie $ "auditId") ^ "/undo") empty in
  let* competing = offer "LVJ" 2 201 in
  let* rebid = offer "SEA" 3 201 in
  int_is ~what:"attempt" 2 (rebid $ "data" $ "attempt");
  let* denied = offer "SEA" 4 409 in
  str_is ~what:"error code" "BID_LIMIT" (error_code denied);
  let* admin_listing = listing () in
  same ~what:"bid validity"
    (l [ b false; b true; b true ])
    (l (map (fun bid -> bid $ "valid") (admin_listing $ "bids")));
  str_is ~what:"status" "WITHDRAWN"
    (Api_json.first (admin_listing $ "bids") $ "status");
  let private_ids =
    List.map (fun item -> item $ "auditId") [ first; competing; rebid ]
  in
  let* audit = admin "/audit?kind=FREE_AGENT_BID" in
  List.iter
    (fun id ->
      str_is ~what:"private notes" note
        (find (by "id" id) (audit $ "entries") $ "after" $ "notes"))
    private_ids;
  let* () =
    Lwt_list.iter_s
      (fun endpoint ->
        let* view = get endpoint in
        ok
          ("no private notes in " ^ endpoint)
          (not (contains (Yojson.Safe.to_string view) note));
        let transactions =
          match view $? "transactions" with Some t -> t | None -> l []
        in
        ok
          ("no private bids in " ^ endpoint)
          (not
             (exists
                (fun e -> List.exists (equal (e $ "id")) private_ids)
                transactions));
        Lwt.return_unit)
      [
        "/transactions";
        "/transactions?kind=FREE_AGENT_BID";
        "/teams/SEA";
        "/teams/LVJ";
        "/players/" ^ slug_c;
        "/free-agents";
      ]
  in
  let* agents = get "/free-agents" in
  let public_listing = find (by "id" (listed $ "id")) (agents $ "freeAgents") in
  same ~what:"public salaryCost" null (public_listing $ "salaryCost");
  ok "no public bids" (not (has "bids" public_listing));
  ok "no public attemptsUsed" (not (has "attemptsUsed" public_listing));
  let award ?code bid =
    write ?code (route ^ "/award") (o [ ("bidId", bid $ "data" $ "id") ])
  in
  let* denied = award ~code:409 first in
  str_is ~what:"error code" "BID_UNAVAILABLE" (error_code denied);
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (first $ "data" $ "id") ]
        "UPDATE FreeAgentBid SET status='PENDING',decidedAt=NULL WHERE id=?");
  let* current = listing () in
  same ~what:"valid" (b false) (Api_json.first (current $ "bids") $ "valid");
  let* overview = admin "/overview" in
  int_is ~what:"pendingBids" 2 (overview $ "pendingBids");
  let* denied = award ~code:409 first in
  str_is ~what:"error code" "BID_UNAVAILABLE" (error_code denied);
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (first $ "data" $ "id") ]
        "UPDATE FreeAgentBid SET status='WITHDRAWN',decidedAt=createdAt WHERE \
         id=?");
  let* signing = award rebid in
  int_is ~what:"salaryCost" 3 (signing $ "data" $ "salaryCost");
  let* feed = get "/transactions" in
  same ~what:"latest transaction" (signing $ "auditId")
    (Api_json.first (feed $ "transactions") $ "id");
  let* player = get ("/players/" ^ slug_c) in
  str_is ~what:"team" "SEA" (player $ "player" $ "team");
  let* settled = listing () in
  same ~what:"statuses"
    (strs [ "WITHDRAWN"; "REJECTED"; "APPROVED" ])
    (l (map (fun bid -> bid $ "status") (settled $ "bids")));
  ok "settled bids are decided without cap room"
    (for_all
       (fun bid -> truthy (bid $ "decidedAt") && is_null (bid $ "capRoomAfter"))
       (settled $ "bids"));
  let* released =
    write
      ("/players/" ^ slug_c ^ "/release")
      (o [ ("fromTeam", s "SEA"); ("reason", s "Fixture release") ])
  in
  str_is ~what:"status" "AVAILABLE" (released $ "data" $ "status");
  same ~what:"listing id" (listed $ "id") (released $ "data" $ "id");
  let* reopened = listing () in
  int_is ~what:"bidRound" 2 (reopened $ "bidRound");
  same ~what:"attemptsUsed"
    (o [ ("SEA", i 2); ("LVJ", i 1) ])
    (reopened $ "attemptsUsed");
  same ~what:"bids" (l []) (reopened $ "bids");
  let* _ = award ~code:400 rebid in
  let* denied = offer ~round:2 "SEA" 2 409 in
  str_is ~what:"error code" "BID_LIMIT" (error_code denied);
  let* _ = offer "LVJ" 2 409 in
  let* other = offer ~round:2 "LVJ" 2 201 in
  int_is ~what:"attempt" 2 (other $ "data" $ "attempt");
  let* _ =
    write ~code:409 (route ^ "/close") (o [ ("expectedBidRound", i 1) ])
  in
  let* current = listing () in
  str_is ~what:"status" "PENDING" (Api_json.first (current $ "bids") $ "status");
  let* _ =
    write (route ^ "/close")
      (o [ ("expectedBidRound", i 2); ("reason", s "Fixture closure") ])
  in
  let* closed = listing () in
  str_is ~what:"status" "WITHDRAWN" (closed $ "status");
  str_is ~what:"bid status" "WITHDRAWN"
    (Api_json.first (closed $ "bids") $ "status");
  ok "the bid is decided"
    (truthy (Api_json.first (closed $ "bids") $ "decidedAt"));
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (first $ "data" $ "id") ]
        "UPDATE FreeAgentBid SET status='PENDING', decidedAt=NULL WHERE id=?");
  let* overview = admin "/overview" in
  int_is ~what:"pendingBids" 0 (overview $ "pendingBids");
  let* _ = write ~code:201 "/free-agents" (o [ ("playerSlug", s slug_c) ]) in
  Expect.string ~what:"bid status" "WITHDRAWN"
    (database (fun db ->
         Value.text
           (Database.one db
              ~params:[ vint (first $ "data" $ "id") ]
              "SELECT status FROM FreeAgentBid WHERE id=?")
           "status"));
  Lwt.return_unit

let job api ?(confirmation = []) ?(cancel = false) ?at_start ?while_running
    ?expected_preview mode =
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api in
  let database use = Api_http.database api use in
  let series_id = List.assoc_opt "seriesId" confirmation in
  let* planned =
    write "/simulate/preview"
      (o
         (("mode", s mode)
         ::
         (match series_id with
         | Some id -> [ ("seriesId", id) ]
         | None -> [])))
  in
  let plan_version = planned $ "planVersion" in
  let preview = without "planVersion" planned in
  let* status = get "/status" in
  let phase = str (status $ "phase") in
  let scheduled =
    if phase = "REGULAR_SEASON" then
      Some
        (database (fun db ->
             Database.query db
               ~params:[ vint (preview $ "fromDay"); vint (preview $ "toDay") ]
               {|SELECT id FROM Game WHERE seasonId=(SELECT currentSeasonId FROM LeagueSettings)
                   AND status='SCHEDULED' AND stage='REGULAR_SEASON' AND day BETWEEN ? AND ? ORDER BY id|}
             |> List.map (fun row -> Value.int row "id")))
    else None
  in
  Option.iter
    (fun ids ->
      int_is ~what:"scheduled games" (List.length ids) (preview $ "gameCount"))
    scheduled;
  Expect.matching ~what:"planVersion"
    (Expect.regexp "^[0-9a-f]{64}$")
    (str plan_version);
  (match expected_preview with
  | Some expected -> same ~what:"preview" expected preview
  | None -> ok "games to simulate" (int (preview $ "gameCount") > 0));
  let release = Option.map (fun start -> start ()) at_start in
  let* result =
    Lwt.finalize
      (fun () ->
        let* result =
          write ~code:202 "/simulate"
            (o
               ((("mode", s mode) :: confirmation)
               @ [ ("planVersion", plan_version) ]))
        in
        let* () =
          if cancel then
            Lwt.map ignore
              (write ("/simulate/" ^ num (result $ "id") ^ "/cancel") empty)
          else Lwt.return_unit
        in
        let* () =
          match while_running with
          | Some f -> f result
          | None -> Lwt.return_unit
        in
        Lwt.return result)
      (fun () ->
        Option.iter (fun release -> release ()) release;
        Lwt.return_unit)
  in
  let until = Unix.gettimeofday () +. 120. in
  let rec poll result =
    if equal (result $ "status") (s "RUNNING") && Unix.gettimeofday () < until
    then
      let* () = Lwt_unix.sleep 0.05 in
      let* result = admin ("/simulate/" ^ num (result $ "id")) in
      poll result
    else Lwt.return result
  in
  let* result = poll result in
  str_is
    ~what:("job status of " ^ show result)
    (if cancel then "CANCELLED" else "COMPLETED")
    (result $ "status");
  let game_ids = List.map int (list (result $ "gameIds")) in
  int_is ~what:"completedGames" (List.length game_ids)
    (result $ "completedGames");
  if not cancel then begin
    let completed = int (result $ "completedGames") in
    Expect.int ~what:"distinct game ids" completed (distinct game_ids);
    if truthy (preview $ "upperBound") then
      ok "a bounded completed game count"
        (completed > 0 && completed <= int (preview $ "gameCount"))
    else int_is ~what:"completedGames" completed (preview $ "gameCount");
    Option.iter
      (fun ids ->
        ok "the scheduled games were simulated"
          (List.sort compare game_ids = ids))
      scheduled;
    let series =
      match series_id with Some id -> vjson id | None -> Value.Null
    in
    let committed =
      database (fun db ->
          Value.int
            (Database.one db
               ~params:
                 [
                   Value.Text (Yojson.Safe.to_string (result $ "gameIds"));
                   Value.Text phase;
                   series;
                   series;
                 ]
               {|SELECT COUNT(*) AS n FROM Game WHERE id IN (SELECT value FROM json_each(?))
                   AND seasonId=(SELECT currentSeasonId FROM LeagueSettings) AND stage=? AND status='FINAL'
                   AND (? IS NULL OR seriesId=?)|})
            "n")
    in
    Expect.int ~what:"committed games" completed committed
  end;
  ok "a job audit id" (truthy (result $ "auditId"));
  Lwt.return result

let engine_flow api proposal expired_slug =
  let call = Api_http.call api and get = Api_http.get api in
  let admin = Api_http.admin api and write = Api_http.write api in
  let advance = Api_http.advance api in
  let database use = Api_http.database api use in
  let fixture_player n = List.nth Fixture.fixture_players n in
  let* opening = get "/schedule" in
  int_is ~what:"opening day" 1 (opening $ "day");
  ok "opening day games are scheduled"
    (length (opening $ "games") > 0
    && for_all
         (fun g ->
           equal (g $ "day") (i 1) && equal (g $ "status") (s "SCHEDULED"))
         (opening $ "games"));
  database (fun db ->
      Database.exec db
        {|UPDATE Game SET day = (SELECT MAX(day) + 1 FROM Game WHERE stage='REGULAR_SEASON')
          WHERE stage='REGULAR_SEASON' AND day=1|});
  let* idle =
    job api
      ~expected_preview:
        (o
           [
             ("mode", s "DAY");
             ("fromDay", i 1);
             ("toDay", i 1);
             ("gameCount", i 0);
             ("upperBound", b false);
           ])
      "DAY"
  in
  same ~what:"gameIds" (l []) (idle $ "gameIds");
  int_is ~what:"fromDay" 1 (idle $ "fromDay");
  int_is ~what:"toDay" 1 (idle $ "toDay");
  let* before_day = call "/status" in
  let* stale_plan = write "/simulate/preview" (o [ ("mode", s "WEEK") ]) in
  int_is ~what:"simDay" 1 (before_day.value $ "simDay");
  let* day = job api "DAY" in
  let* stale_confirmation =
    write ~code:409 "/simulate"
      (o
         [
           ("mode", s "WEEK");
           ("confirmed", b true);
           ("planVersion", stale_plan $ "planVersion");
         ])
  in
  str_is ~what:"error code" "SIMULATION_PLAN_STALE"
    (error_code stale_confirmation);
  let* after_day =
    call ~headers:[ ("If-None-Match", header before_day "etag") ] "/status"
  in
  let sim_day = int (after_day.value $ "simDay") in
  Expect.int ~what:"simDay" (int (before_day.value $ "simDay") + 1) sim_day;
  let* schedule = get "/schedule" in
  int_is ~what:"day" 2 (schedule $ "day");
  let schedule_path = "/schedule?team=LAL&stage=REGULAR_SEASON&limit=2" in
  let* first_page = get schedule_path in
  int_is ~what:"nextOffset" 2 (first_page $ "nextOffset");
  let* second_page =
    get (schedule_path ^ "&offset=" ^ num (first_page $ "nextOffset"))
  in
  let expected =
    database (fun db ->
        Database.query db
          {|SELECT g.id FROM Game g JOIN Team t ON t.id IN (g.homeTeamId,g.awayTeamId)
            WHERE t.abbreviation='LAL' ORDER BY g.day,g.id LIMIT 4|}
        |> List.map (fun row -> i (Value.int row "id")))
  in
  Expect.int ~what:"expected games" 4 (List.length expected);
  same ~what:"paged games" (l expected)
    (l
       (List.map
          (fun g -> g $ "id")
          (list (first_page $ "games") @ list (second_page $ "games"))));
  let* game = get ("/games/" ^ num (first (day $ "gameIds"))) in
  str_is ~what:"status" "FINAL" (game $ "game" $ "status");
  same ~what:"home points"
    (game $ "game" $ "homeScore")
    (game $ "home" $ "totals" $ "points");
  ok "away lines" (length (game $ "away" $ "lines") >= 5);
  let margin =
    int (game $ "game" $ "homeScore") - int (game $ "game" $ "awayScore")
  in
  int_is ~what:"home plusMinus" margin (game $ "home" $ "totals" $ "plusMinus");
  int_is ~what:"away plusMinus" (-margin)
    (game $ "away" $ "totals" $ "plusMinus");
  Expect.int ~what:"line plusMinus" (margin * 5)
    (List.fold_left
       (fun sum line -> sum + int (line $ "plusMinus"))
       0
       (list (game $ "home" $ "lines")));
  let* stats = get "/leaders?stat=PTS" in
  ok "leaders" (length (stats $ "leaders") > 0);
  let* player_stats =
    get ("/players/" ^ str (first (stats $ "leaders") $ "player" $ "slug"))
  in
  ok "current season games"
    (int (player_stats $ "currentSeasonStats" $ "games") > 0);
  ok "game log points"
    (float (first (player_stats $ "gameLog") $ "line" $ "points") > 0.);
  let* _ = write ~code:400 "/simulate" (o [ ("mode", s "WEEK") ]) in
  let* cancelled =
    job api "WEEK"
      ~confirmation:[ ("confirmed", b true) ]
      ~cancel:true
      ~at_start:(fun () ->
        let lock = Seed.Sql.open_db api.db_path in
        Seed.Sql.exec lock "BEGIN IMMEDIATE";
        fun () ->
          Seed.Sql.exec lock "ROLLBACK";
          Seed.Sql.close lock)
      ~while_running:(fun running ->
        let* current = admin ("/simulate/" ^ num (running $ "id")) in
        str_is ~what:"job status" "RUNNING" (current $ "status");
        let* schedule =
          get
            (sprintf "/schedule?stage=REGULAR_SEASON&day=%d&limit=1"
               (sim_day + 1))
        in
        Expect.int ~what:"games" 1 (length (schedule $ "games"));
        str_is ~what:"status" "SCHEDULED" (first (schedule $ "games") $ "status");
        let* busy =
          write ~code:409 "/popularity"
            (o [ ("value", i 71); ("reason", s "A write during simulation") ])
        in
        str_is ~what:"error code" "SIMULATION_BUSY" (error_code busy);
        Lwt.return_unit)
  in
  same ~what:"gameIds" (l []) (cancelled $ "gameIds");
  int_is ~what:"fromDay" sim_day (cancelled $ "fromDay");
  int_is ~what:"toDay" sim_day (cancelled $ "toDay");
  let* status = get "/status" in
  int_is ~what:"simDay" sim_day (status $ "simDay");
  let* next_day =
    get (sprintf "/schedule?stage=REGULAR_SEASON&day=%d" (sim_day + 1))
  in
  ok "the next day is still scheduled"
    (for_all (by "status" (s "SCHEDULED")) (next_day $ "games"));
  let* () =
    Lwt_list.iter_s
      (fun mode ->
        let* plan = write "/simulate/preview" (o [ ("mode", s mode) ]) in
        let* _ =
          write ~code:400 "/simulate"
            (o
               [
                 ("mode", s mode);
                 ("confirmed", b true);
                 ("planVersion", plan $ "planVersion");
               ])
        in
        let* _ =
          write ~code:400 "/simulate"
            (o [ ("mode", s mode); ("confirmation", s "FINISH") ])
        in
        Lwt.return_unit)
      [ "TO_DEADLINE"; "TO_END_OF_SEASON" ]
  in
  let signatures =
    l
      (map
         (fun participant -> participant $ "team")
         (proposal $ "participants"))
  in
  let* late = write ~code:201 "/trades" proposal in
  let late = late $ "data" in
  let late_path = "/trades/" ^ num (late $ "id") in
  let* agents = admin "/free-agents" in
  let listing =
    find
      (fun row -> equal (row $ "player" $ "slug") (s (fixture_player 1)))
      (agents $ "freeAgents")
  in
  let stale =
    database (fun db ->
        Database.one db
          ~params:[ vint (listing $ "id") ]
          {|INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost)
              SELECT ?,id,1,1 FROM Team WHERE abbreviation='SEA' RETURNING id|})
  in
  let listing_bid () =
    let* agents = admin "/free-agents" in
    Lwt.return
      (first (find (by "id" (listing $ "id")) (agents $ "freeAgents") $ "bids"))
  in
  let* bid = listing_bid () in
  same ~what:"valid" (b false) (bid $ "valid");
  let* _ =
    write ~code:409
      ("/free-agents/" ^ num (listing $ "id") ^ "/award")
      (o [ ("bidId", field_of stale "id") ])
  in
  let* _ =
    job api "TO_END_OF_SEASON" ~confirmation:[ ("confirmation", s "FINISH") ]
  in
  let* status = get "/status" in
  same ~what:"tradeDeadlinePassed" (b true) (status $ "tradeDeadlinePassed");
  let* bid = listing_bid () in
  str_is ~what:"bid status" "WITHDRAWN" (bid $ "status");
  let* deadline = write "/trades/validate" proposal in
  same ~what:"overridable" (b false)
    (find (by "code" (s "TRADE_DEADLINE")) (deadline $ "issues") $ "overridable");
  let* _ = write ~code:409 "/trades" proposal in
  let* _ =
    write ~code:409 (late_path ^ "/approve")
      (o
         [
           ("signatures", signatures); ("overrideReason", s "Deadline exception");
         ])
  in

  let* to_play_in = advance "REGULAR_SEASON" in
  str_is ~what:"phase" "PLAY_IN" (to_play_in $ "data" $ "phase");
  let* phase_status = call "/status" in
  let phase_tag = header phase_status "etag" in
  let* rolled_back_run = job api "NEXT_GAME" in
  let rollback_to entry reason =
    let path = "/snapshots/" ^ num (entry $ "auditId") in
    let* detail = admin path in
    write (path ^ "/rollback")
      (o
         [
           ("revision", detail $ "revision");
           ("confirmation", s "ROLLBACK");
           ("reason", s reason);
         ])
  in
  let* rollback = rollback_to to_play_in "Replay the phase transition" in
  str_is ~what:"phase" "REGULAR_SEASON" (rollback $ "data" $ "phase");
  let* restored = call ~headers:[ ("If-None-Match", phase_tag) ] "/status" in
  str_is ~what:"phase" "REGULAR_SEASON" (restored.value $ "phase");
  same ~what:"simDay"
    (to_play_in $ "data" $ "simDay")
    (restored.value $ "simDay");
  let* play_in_schedule = get "/schedule?stage=PLAY_IN" in
  same ~what:"play-in games" (l []) (play_in_schedule $ "games");
  let* _ =
    call ~code:404 ("/games/" ^ num (first (rolled_back_run $ "gameIds")))
  in
  let* discarded = admin ("/simulate/" ^ num (rolled_back_run $ "id")) in
  str_is ~what:"status" "FAILED" (discarded $ "status");
  str_is ~what:"error code" "SIMULATION_ROLLED_BACK"
    (discarded $ "error" $ "code");
  same ~what:"gameIds" (l []) (discarded $ "gameIds");
  let* runs = admin "/audit?kind=SIM_RUN" in
  same ~what:"rolledBackById" (rollback $ "auditId")
    (find (by "id" (rolled_back_run $ "auditId")) (runs $ "entries")
    $ "rolledBackById");
  let* advanced = advance "REGULAR_SEASON" in
  str_is ~what:"phase" "PLAY_IN" (advanced $ "data" $ "phase");
  let postseason_asset = last (proposal $ "assets") in
  let postseason_trade =
    o
      [
        ( "participants",
          l
            (List.map
               (fun team -> o [ ("team", team); ("signed", b true) ])
               [ postseason_asset $ "fromTeam"; postseason_asset $ "toTeam" ])
        );
        ("assets", l [ postseason_asset ]);
      ]
  in
  let* _ = write ~code:409 "/trades" postseason_trade in
  let* play_in =
    write ~code:409 (late_path ^ "/approve")
      (o
         [
           ("signatures", signatures);
           ("overrideReason", s "Play-in deadline exception");
         ])
  in
  ok "a TRADE_DEADLINE issue"
    (exists
       (by "code" (s "TRADE_DEADLINE"))
       (play_in $ "error" $ "details" $ "issues"));
  ok "no MISSING_SIGNATURE issue"
    (not
       (exists
          (by "code" (s "MISSING_SIGNATURE"))
          (play_in $ "error" $ "details" $ "issues")));
  let* late_view = admin late_path in
  str_is ~what:"status" "PENDING" (late_view $ "status");
  let* team = get "/teams/LAL" in
  let* _ =
    write ~meth:`PUT "/teams/LAL/rotation"
      (o
         [
           ( "players",
             l
               (List.mapi
                  (fun index p ->
                    o
                      [
                        ("playerSlug", p $ "slug");
                        ("rotationOrder", p $ "rotationOrder");
                        ("isStarter", p $ "isStarter");
                        ( "targetMinutes",
                          if index = 0 then i 31 else p $ "targetMinutes" );
                      ])
                  (list (team $ "roster"))) );
         ])
  in

  let injured_slug, injured_game, manual_slug =
    database (fun db ->
        let row =
          Database.one db
            {|SELECT p.slug, p.id AS playerId, prior.id AS gameId, upcoming.seasonId
              FROM Game upcoming JOIN RosterSpot r ON r.teamId=upcoming.homeTeamId
              JOIN Player p ON p.id=r.playerId JOIN BoxScoreLine b ON b.playerId=p.id
              JOIN Game prior ON prior.id=b.gameId AND prior.seasonId=upcoming.seasonId
              WHERE upcoming.stage='PLAY_IN' AND prior.stage='REGULAR_SEASON' AND prior.revealedAt IS NOT NULL
                AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
              ORDER BY upcoming.day, upcoming.id, prior.day DESC, p.id LIMIT 1|}
        in
        Seed.Sql.run db
          ~params:
            [
              Value.field row "playerId";
              Value.field row "seasonId";
              Value.field row "gameId";
            ]
          {|INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
            VALUES (?,?,?,'Rehearsal injury',1,1)|};
        let manual =
          Database.one db
            {|SELECT p.id,p.slug FROM RosterSpot r JOIN Player p ON p.id=r.playerId
              WHERE r.teamId=(SELECT homeTeamId FROM Game WHERE stage='PLAY_IN' ORDER BY day,id LIMIT 1)
                AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
              LIMIT 1|}
        in
        Seed.Sql.run db
          ~params:[ Value.field manual "id"; Value.field row "seasonId" ]
          "INSERT INTO \
           Injury(playerId,seasonId,description,gamesOut,gamesRemaining) \
           VALUES (?,?,'Manual injury',1,1)";
        (Value.text row "slug", Value.int row "gameId", Value.text manual "slug"))
  in
  let injured_status slug =
    let* view = get ("/players/" ^ slug) in
    Lwt.return (view $ "player" $ "injured")
  in
  let* injured_view = get ("/players/" ^ injured_slug) in
  let injured_player = injured_view $ "player" in
  same ~what:"injured" (b true) (injured_player $ "injured");
  let* injured_box = get ("/games/" ^ string_of_int injured_game) in
  same ~what:"injury playerName" (injured_player $ "name")
    (find (by "playerSlug" (s injured_slug)) (injured_box $ "injuries")
    $ "playerName");
  let* invalid = write ~code:400 "/playoffs/reveal" (o [ ("gameIds", l []) ]) in
  str_is ~what:"field" "gameIds" (error_field invalid);
  let* before_hidden = call "/status" in
  let* next = job api "NEXT_GAME" in
  let* _ =
    call
      ~headers:[ ("If-None-Match", header before_hidden "etag") ]
      ~code:304 "/status"
  in
  let* injured = injured_status injured_slug in
  same ~what:"injured" (b true) injured;
  let* injured = injured_status manual_slug in
  same ~what:"manual injured" (b true) injured;
  let* held = get ("/games/" ^ num (first (next $ "gameIds"))) in
  str_is ~what:"held status" "SCHEDULED" (held $ "game" $ "status");
  same ~what:"held homeScore" null (held $ "game" $ "homeScore");
  same ~what:"held lines" (l []) (held $ "home" $ "lines");
  let held_id = held $ "game" $ "id" in
  let* bracket_admin = admin "/playoffs" in
  ok "the held game is final for the office"
    (exists
       (fun g -> equal (g $ "id") held_id && equal (g $ "status") (s "FINAL"))
       (bracket_admin $ "games"));
  let* _ = advance ~code:409 "PLAY_IN" in
  let* held_reply = call ("/games/" ^ num held_id) in
  let held_game_tag = header held_reply "etag" in
  let* _ = write "/playoffs/reveal" (o [ ("gameIds", next $ "gameIds") ]) in
  let* revealed =
    call ~headers:[ ("If-None-Match", held_game_tag) ] ("/games/" ^ num held_id)
  in
  str_is ~what:"revealed status" "FINAL" (revealed.value $ "game" $ "status");
  let* status = get "/status" in
  ok "the day advanced"
    (int (status $ "simDay") > int (before_hidden.value $ "simDay"));
  let* reveals = admin "/audit?kind=POSTSEASON_REVEAL" in
  let* status = get "/status" in
  same ~what:"reveal simDay" (status $ "simDay")
    (first (reveals $ "entries") $ "simDay");
  let* injured = injured_status injured_slug in
  same ~what:"injured" (b false) injured;
  let* injured = injured_status manual_slug in
  same ~what:"manual injured" (b false) injured;
  let* rest = job api "FINISH_ROUND" ~confirmation:[ ("confirmed", b true) ] in
  let* _ = advance ~code:409 "PLAY_IN" in
  let* status = get "/status" in
  str_is ~what:"phase" "PLAY_IN" (status $ "phase");
  let* schedule = get "/schedule" in
  same ~what:"day" (held $ "game" $ "day") (schedule $ "day");
  let* _ = write "/playoffs/reveal" (o [ ("gameIds", rest $ "gameIds") ]) in
  let* playoffs = get "/playoffs" in
  Expect.int ~what:"play-in games" 6 (length (playoffs $ "playIn"));
  let* advanced = advance "PLAY_IN" in
  str_is ~what:"phase" "PLAYOFFS" (advanced $ "data" $ "phase");
  let* before_series = call "/status" in
  let* bracket = call "/playoffs" in
  let* final_scope =
    write "/simulate/preview" (o [ ("mode", s "FINISH_PLAYOFFS") ])
  in
  same ~what:"upperBound" (b true) (final_scope $ "upperBound");
  int_is ~what:"gameCount" 105 (final_scope $ "gameCount");
  Expect.int ~what:"days" 54
    (int (final_scope $ "toDay") - int (final_scope $ "fromDay"));
  let series_id = last (bracket.value $ "series") $ "id" in
  let* other =
    write "/simulate/preview"
      (o
         [
           ("mode", s "FINISH_SERIES");
           ("seriesId", first (bracket.value $ "series") $ "id");
         ])
  in
  let* selected_scope =
    write "/simulate/preview"
      (o [ ("mode", s "FINISH_SERIES"); ("seriesId", series_id) ])
  in
  same ~what:"fromDay" (selected_scope $ "fromDay") (other $ "fromDay");
  same ~what:"gameCount" (selected_scope $ "gameCount") (other $ "gameCount");
  differ ~what:"planVersion"
    (selected_scope $ "planVersion")
    (other $ "planVersion");
  let* stale_series =
    write ~code:409 "/simulate"
      (o
         [
           ("mode", s "FINISH_SERIES");
           ("seriesId", series_id);
           ("confirmed", b true);
           ("planVersion", other $ "planVersion");
         ])
  in
  str_is ~what:"error code" "SIMULATION_PLAN_STALE" (error_code stale_series);
  let* series =
    job api "FINISH_SERIES"
      ~confirmation:[ ("confirmed", b true); ("seriesId", series_id) ]
  in
  let* after = admin "/playoffs" in
  let after_series = after $ "games" in
  ok "the series games belong to the series"
    (for_all
       (fun id ->
         match find_opt (by "id" id) after_series with
         | Some g -> equal (g $ "seriesId") series_id
         | None -> false)
       (series $ "gameIds"));
  let others =
    filter
      (fun g ->
        truthy (g $ "seriesId") && not (equal (g $ "seriesId") series_id))
      after_series
  in
  Expect.int ~what:"other series games" 7 (List.length others);
  ok "other series are still scheduled"
    (List.for_all (by "status" (s "SCHEDULED")) others);
  ok "at least four games" (int (series $ "completedGames") >= 4);
  let* after = admin "/playoffs" in
  let next_hidden =
    find (by "id" (nth (series $ "gameIds") 1)) (after $ "games")
  in
  let* _ = call ~code:404 ("/games/" ^ num (next_hidden $ "id")) in
  let* _ =
    write ~code:409 "/playoffs/reveal"
      (o [ ("gameIds", l [ next_hidden $ "id" ]) ])
  in
  let* after = admin "/playoffs" in
  let series_ids = list (series $ "gameIds") in
  ok "the series stays hidden"
    (for_all
       (fun game ->
         (not (List.exists (equal (game $ "id")) series_ids))
         || not (truthy (game $ "revealed")))
       (after $ "games"));
  let* _ =
    call
      ~headers:[ ("If-None-Match", header before_series "etag") ]
      ~code:304 "/status"
  in
  let* _ =
    call
      ~headers:[ ("If-None-Match", header bracket "etag") ]
      ~code:304 "/playoffs"
  in
  let injured_playoff_slug =
    database (fun db ->
        let game_id = vint (first (series $ "gameIds")) in
        let found =
          Database.one db ~params:[ game_id ]
            {|SELECT p.slug, p.id AS playerId, g.seasonId FROM Game g
              JOIN RosterSpot r ON r.teamId=g.homeTeamId JOIN Player p ON p.id=r.playerId
              WHERE g.id=? AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
              ORDER BY p.id LIMIT 1|}
        in
        Seed.Sql.run db
          ~params:
            [
              Value.field found "playerId";
              Value.field found "seasonId";
              game_id;
            ]
          {|INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
            VALUES (?,?,?,'Rehearsal playoff injury',10,10)|};
        Value.text found "slug")
  in
  let* playoffs = get "/playoffs" in
  ok "no public series winners"
    (for_all
       (fun series -> is_null (series $ "winnerTeam"))
       (playoffs $ "series"));
  let* injured = injured_status injured_playoff_slug in
  same ~what:"playoff injury hidden" (b false) injured;
  let injury_feed_count () =
    let* feed = get "/transactions?kind=INJURY_EDIT&limit=100" in
    Lwt.return
      (List.length
         (filter
            (fun entry ->
              equal (entry $ "playerSlug") (s injured_playoff_slug)
              && contains (str (entry $ "summary")) "Rehearsal playoff injury")
            (feed $ "transactions")))
  in
  let expect_feed count =
    let* actual = injury_feed_count () in
    Expect.int ~what:"injury feed entries" count actual;
    Lwt.return_unit
  in
  let* () = expect_feed 0 in
  let reveal_series = o [ ("gameIds", series $ "gameIds") ] in
  let* reveal = write "/playoffs/reveal" reveal_series in
  let* () = expect_feed 1 in
  let* injuries = admin "/audit?kind=INJURY_EDIT" in
  ok "an injury audit from the reveal"
    (exists
       (fun entry ->
         equal (entry $ "after" $ "sourceAuditId") (reveal $ "auditId"))
       (injuries $ "entries"));
  let* overview = admin "/overview" in
  let* recent = admin "/audit?limit=10" in
  same ~what:"overview audit" (recent $ "entries") (overview $ "audit");
  same ~what:"latest audit" (reveal $ "auditId")
    (first (overview $ "audit") $ "id");
  let* _ = write ~code:409 "/playoffs/reveal" reveal_series in
  let* () = expect_feed 1 in
  let* _ = write ("/audit/" ^ num (reveal $ "auditId") ^ "/undo") empty in
  let* () = expect_feed 0 in
  let* _ = write "/playoffs/reveal" reveal_series in
  let* () = expect_feed 1 in
  let* public_bracket =
    call ~headers:[ ("If-None-Match", header bracket "etag") ] "/playoffs"
  in
  ok "a public series winner"
    (exists
       (fun s -> truthy (s $ "winnerTeam"))
       (public_bracket.value $ "series"));
  let* status = get "/status" in
  ok "the day advanced"
    (int (status $ "simDay") > int (before_series.value $ "simDay"));
  let* injured = injured_status injured_playoff_slug in
  same ~what:"playoff injury" (b true) injured;
  let* finish =
    job api "FINISH_PLAYOFFS" ~confirmation:[ ("confirmation", s "FINISH") ]
  in
  let completion = finish $ "completion" in
  same ~what:"seasonCompleted" (b true) (completion $ "seasonCompleted");
  same ~what:"stageCompleted" (b true) (completion $ "stageCompleted");
  ok "the finals completed"
    (exists (equal (s "FINALS")) (completion $ "completedRounds"));
  ok "a champion" (int (completion $ "championTeamId") > 0);
  let* playoffs = get "/playoffs" in
  ok "the finals stay hidden"
    (for_all
       (fun series ->
         (not (equal (series $ "round") (s "FINALS")))
         || is_null (series $ "winnerTeam"))
       (playoffs $ "series"));
  let* _ = advance ~code:409 "PLAYOFFS" in
  let* status = get "/status" in
  str_is ~what:"phase" "PLAYOFFS" (status $ "phase");
  let* all_games = admin "/playoffs" in
  let games = filter (fun g -> truthy (g $ "seriesId")) (all_games $ "games") in
  Expect.int ~what:"game id layout" 1
    (distinct
       (List.map
          (fun g ->
            int (g $ "id")
            - int (g $ "seriesGameNumber")
            - (7 * int (g $ "seriesId")))
          games));
  let opening_ids =
    map (fun series -> series $ "id") (bracket.value $ "series")
  in
  let opening g = List.exists (equal (g $ "seriesId")) opening_ids in
  let round =
    List.filter (fun g -> opening g && not (truthy (g $ "revealed"))) games
  in
  let hidden = List.nth round (List.length round - 1) in
  let round = take (List.length round - 1) round in
  let later = List.find (fun g -> not (opening g)) games in
  let published = List.map (fun g -> g $ "id") round in
  let* _ = write "/playoffs/reveal" (o [ ("gameIds", l published) ]) in
  let* partial = get "/playoffs" in
  let partial_round = partial $ "series" in
  Expect.int ~what:"series" 8 (length partial_round);
  Expect.int ~what:"undecided series" 1
    (List.length
       (filter (fun s -> not (truthy (s $ "winnerTeam"))) partial_round));
  str_is ~what:"hidden game status" "SCHEDULED"
    (last (find (by "id" (hidden $ "seriesId")) partial_round $ "games")
    $ "status");
  let* later_schedule = get ("/schedule?day=" ^ num (later $ "day")) in
  same ~what:"later games" (l []) (later_schedule $ "games");
  let* _ = call ~code:404 ("/games/" ^ num (later $ "id")) in
  let* _ =
    write "/playoffs/reveal"
      (o
         [
           ( "gameIds",
             l
               (filter
                  (fun id -> not (List.exists (equal id) published))
                  (finish $ "gameIds")) );
         ])
  in
  let* finished_bracket = get "/playoffs" in
  Expect.int ~what:"series" 15 (length (finished_bracket $ "series"));
  let winner =
    find (by "round" (s "FINALS")) (finished_bracket $ "series") $ "winnerTeam"
  in
  let* champion = get ("/teams/" ^ str winner) in
  same ~what:"champion"
    (completion $ "championTeamId")
    (champion $ "team" $ "id");
  let* advanced = advance "PLAYOFFS" in
  str_is ~what:"phase" "COMPLETE" (advanced $ "data" $ "phase");
  let* late_view = admin late_path in
  str_is ~what:"late trade" "REJECTED" (late_view $ "status");
  let* closed = write ~code:409 "/trades" postseason_trade in
  same ~what:"overridable" (b false)
    (find
       (by "code" (s "INVALID_PHASE"))
       (closed $ "error" $ "details" $ "issues")
    $ "overridable");
  database (fun db ->
      Database.exec db
        "UPDATE DraftPick SET ownerTeamId=2 WHERE draftYear=2027 AND \
         originalTeamId=3 AND round=2");
  let* draft = get "/draft?season=2027" in
  same ~what:"pick owner"
    (postseason_asset $ "fromTeam")
    (find (by "id" (postseason_asset $ "pickId")) (draft $ "picks")
    $ "ownerTeam");
  let* rollover = advance "COMPLETE" in
  int_is ~what:"seasonYear" 2027 (rollover $ "data" $ "seasonYear");
  let* feed = get "/transactions" in
  let phase = first (feed $ "transactions") in
  same ~what:"phase transaction" (rollover $ "auditId") (phase $ "id");
  int_is ~what:"seasonYear" 2027 (phase $ "seasonYear");
  int_is ~what:"simDay" 0 (phase $ "simDay");
  let* old_feed = get "/transactions?season=2026" in
  ok "the rollover is not in 2026"
    (not (exists (by "id" (phase $ "id")) (old_feed $ "transactions")));
  let* expansion_state = admin "/expansion" in
  int_is ~what:"expansion season" 2026 (expansion_state $ "seasonYear");
  let* _ =
    write ~code:409 ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("rosterMax", i 17);
           ("reason", s "Late vote");
         ])
  in
  let* settings = admin "/settings" in
  int_is ~what:"rosterMax" 15 (settings $ "rosterMax");
  let* expired = get ("/players/" ^ expired_slug) in
  same ~what:"expired contract" null (expired $ "contract");
  let* carried = get "/free-agents?season=2027" in
  let carried = carried $ "freeAgents" in
  List.iter
    (fun slug ->
      ok
        ("a carried listing for " ^ slug)
        (exists
           (fun listing ->
             equal (listing $ "player" $ "slug") (s slug)
             && equal (listing $ "status") (s "AVAILABLE"))
           carried))
    [ fixture_player 0; fixture_player 1; expired_slug ];
  let* old_agents = get "/free-agents?season=2026" in
  let historical =
    find
      (fun row -> equal (row $ "player" $ "slug") (s expired_slug))
      (old_agents $ "freeAgents")
  in
  str_is ~what:"status" "SIGNED" (historical $ "status");
  str_is ~what:"signedTeam" "LAL" (historical $ "signedTeam");
  same ~what:"freeAgent" (b true) (historical $ "player" $ "freeAgent");
  same ~what:"allowedTeams" (l [])
    (find (fun row -> equal (row $ "player" $ "slug") (s expired_slug)) carried
    $ "allowedTeams");
  let* old_popularity = get "/popularity?season=2026" in
  same ~what:"2026 popularity"
    (o [ ("value", i 50); ("history", l []); ("nextOffset", null) ])
    old_popularity;
  let* _ =
    write "/popularity"
      (o [ ("value", i 60); ("reason", s "New-season popularity") ])
  in
  let* old_popularity = get "/popularity?season=2026" in
  int_is ~what:"2026 popularity" 50 (old_popularity $ "value");
  let* new_popularity = get "/popularity?season=2027" in
  int_is ~what:"2027 popularity" 60 (new_popularity $ "value");
  let* advanced = advance "OFFSEASON" in
  str_is ~what:"phase" "DRAFT_LOTTERY" (advanced $ "data" $ "phase");
  let* lottery_run = write "/lottery/run" empty in
  let lottery_board = lottery_run $ "data" in
  let lottery = lottery_board $ "lottery" in
  let board_picks = list (lottery_board $ "picks") in
  let first_round = take 32 board_picks
  and second_round = drop 32 board_picks in
  let draw = List.rev (map (fun slot -> slot $ "team") (lottery $ "slots")) in
  same ~what:"lottery order" (l draw)
    (l (List.map (fun p -> p $ "originalTeam") (take 16 first_round)));
  let worst = List.map (fun p -> p $ "originalTeam") second_round in
  same ~what:"non-lottery order"
    (l (List.filter (fun team -> not (List.exists (equal team) draw)) worst))
    (l (List.map (fun p -> p $ "originalTeam") (drop 16 first_round)));
  let* standings = get "/standings?season=2026" in
  let standing_rows =
    List.concat_map
      (fun c -> list (c $ "teams"))
      (list (standings $ "conferences"))
  in
  let wins =
    List.map
      (fun team -> int (List.find (by "team" team) standing_rows $ "wins"))
      worst
  in
  Expect.check
    (wins = List.sort compare wins)
    "Expected second-round order by wins";
  List.iter
    (fun pick ->
      same ~what:"pick owner"
        (find (by "id" (pick $ "id")) (draft $ "picks") $ "ownerTeam")
        (pick $ "ownerTeam"))
    board_picks;
  Expect.int ~what:"lottery slots" 16 (length (lottery $ "slots"));
  let* public_draft = get "/draft" in
  same ~what:"public slots" (l []) (public_draft $ "lottery" $ "slots");
  let secret_picks =
    List.filter
      (fun p ->
        (match p $ "pickNumber" with `Null -> true | n -> float n <= 16.)
        && not (is_null (p $ "ownerTeam")))
      board_picks
  in
  ok "secret picks" (secret_picks <> []);
  let team_pick_number pick =
    let* team = get ("/teams/" ^ str (pick $ "ownerTeam")) in
    Lwt.return (find (by "id" (pick $ "id")) (team $ "picks") $ "pickNumber")
  in
  let* () =
    Lwt_list.iter_p
      (fun pick ->
        let* number = team_pick_number pick in
        same ~what:"hidden pick number" null number;
        Lwt.return_unit)
      secret_picks
  in
  let revealed_pick =
    List.find (fun pick -> equal (pick $ "pickNumber") (i 16)) secret_picks
  in
  let reveal_first =
    o [ ("expectedSeasonYear", i 2027); ("expectedRevealedCount", i 0) ]
  in
  let* revealed = write "/lottery/reveal" reveal_first in
  int_is ~what:"revealedCount" 1
    (revealed $ "data" $ "lottery" $ "revealedCount");
  let* _ = write ~code:409 "/lottery/reveal" reveal_first in
  let* _ = advance ~code:409 "DRAFT_LOTTERY" in
  let* number = team_pick_number revealed_pick in
  int_is ~what:"revealed pick number" 16 number;
  let* partial = get "/draft" in
  same ~what:"partial slots"
    (l (take 1 (list (lottery $ "slots"))))
    (partial $ "lottery" $ "slots");
  int_is ~what:"slot pick number" 16
    (first (partial $ "lottery" $ "slots") $ "pickNumber");
  Expect.int ~what:"numbered picks" 49
    (List.length
       (filter (fun p -> not (is_null (p $ "pickNumber"))) (partial $ "picks")));
  let* () =
    Lwt_list.iter_s
      (fun pick ->
        same ~what:"hidden draft pick" null
          (find (by "id" (pick $ "id")) (partial $ "picks") $ "pickNumber");
        let* number = team_pick_number pick in
        same ~what:"hidden team pick" null number;
        Lwt.return_unit)
      (List.filter
         (fun pick -> not (equal (pick $ "id") (revealed_pick $ "id")))
         secret_picks)
  in
  let* _ =
    write "/lottery/reveal"
      (o
         [
           ("count", i 15);
           ("expectedSeasonYear", i 2027);
           ("expectedRevealedCount", i 1);
         ])
  in
  let* public_draft = get "/draft" in
  Expect.int ~what:"revealed slots" 16
    (length (public_draft $ "lottery" $ "slots"));
  let* advanced = advance "DRAFT_LOTTERY" in
  str_is ~what:"phase" "DRAFT" (advanced $ "data" $ "phase");
  let* office_draft = admin "/draft" in
  let* () =
    Lwt_list.iter_s
      (fun pick ->
        Lwt.map ignore
          (write ~meth:`PATCH
             ("/draft/picks/" ^ num (pick $ "id"))
             (o
                [
                  ("status", s "FORFEITED");
                  ("expectedStatus", pick $ "status");
                  ("expectedOwnerTeam", pick $ "ownerTeam");
                  ("reason", s "Complete the rollover rehearsal");
                ])))
      (list (office_draft $ "picks"))
  in
  let* advanced = advance "DRAFT" in
  str_is ~what:"phase" "FREE_AGENCY" (advanced $ "data" $ "phase");
  let* agents = admin "/free-agents" in
  let restricted =
    find
      (fun row -> equal (row $ "player" $ "slug") (s (fixture_player 1)))
      (agents $ "freeAgents")
  in
  same ~what:"allowedTeams" (strs [ "SEA" ]) (restricted $ "allowedTeams");
  let* _ =
    write ~code:409
      ("/free-agents/" ^ num (restricted $ "id") ^ "/bids")
      (o
         [
           ("team", s "LVJ");
           ("salaryCost", i 1);
           ("expectedBidRound", restricted $ "bidRound");
         ])
  in
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint (restricted $ "id"); vint (restricted $ "bidRound") ]
        "INSERT INTO \
         FreeAgentBid(freeAgentId,teamId,attempt,salaryCost,bidRound) \
         VALUES(?,1,1,1,?)";
      Seed.Sql.run db
        ~params:[ vint (restricted $ "id") ]
        "UPDATE FreeAgent SET bidRound=bidRound+1 WHERE id=?");
  let* overview = admin "/overview" in
  int_is ~what:"pendingBids" 0 (overview $ "pendingBids");
  let* advanced = advance "FREE_AGENCY" in
  str_is ~what:"phase" "REGULAR_SEASON" (advanced $ "data" $ "phase");
  Lwt.return_unit

let phase_to db phase =
  Database.exec db
    (sprintf "UPDATE SimSeason SET phase='%s' WHERE startYear=2026" phase)

let production_seed { api; _ } =
  let get = Api_http.get api in
  let* teams = get "/teams" in
  Expect.int ~what:"teams" 32 (length (teams $ "teams"));
  let* jokic = get "/players?q=nikola%20jokic" in
  str_is ~what:"slug" "nikola-jokic" (first (jokic $ "players") $ "slug");
  let* jokic = get "/players?q=joki%C4%87" in
  str_is ~what:"slug" "nikola-jokic" (first (jokic $ "players") $ "slug");
  let* lebron = get "/players/lebron-james" in
  ok "historical stats" (length (lebron $ "historicalStats") > 0);
  let* lal = get "/teams/LAL" in
  int_is ~what:"roster count" 15 (lal $ "cap" $ "rosterCount");
  Lwt.return_unit

let popularity_offsets { api; _ } =
  let get = Api_http.get api in
  Api_http.database api (fun db ->
      Database.exec db
        {|WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<100002)
          INSERT INTO PopularityLog(seasonId,previousValue,newValue,reason)
            SELECT 1,50,51,'Edit '||i FROM seq|});
  let* page = get "/popularity?offset=100000&limit=1" in
  str_is ~what:"reason" "Edit 2" (first (page $ "history") $ "reason");
  int_is ~what:"nextOffset" 100001 (page $ "nextOffset");
  let* last_page = get ("/popularity?offset=" ^ num (page $ "nextOffset")) in
  str_is ~what:"reason" "Edit 1" (first (last_page $ "history") $ "reason");
  same ~what:"nextOffset" null (last_page $ "nextOffset");
  Lwt.return_unit

let added_column_migration () =
  let scratch = Filename.temp_dir "nba-upgrade-checkpoint-" "" in
  Lwt.finalize
    (fun () ->
      let db_path = scratch / "league.db" in
      let snapshot_dir = scratch / "snapshots" in
      ignore (Fixture.prepare ~synthetic:true seed_path db_path);
      Database.with_db db_path (fun db ->
          Database.exec db
            {|INSERT INTO PlayoffSeries(seasonId,round,conference,slot,higherSeedTeamId,lowerSeedTeamId)
                VALUES(1,'FIRST_ROUND','EAST','E-1-8',1,2);
              INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,seed,status,homeScore,awayScore,seriesId,seriesGameNumber)
                VALUES(1,'PLAYOFFS',1,1,2,1,'FINAL',100,90,last_insert_rowid(),1);
              INSERT INTO BoxScoreLine SELECT g.id,r.playerId,r.teamId,1,30,NULL,2,0,0,0,0,0,0,0,0,1,1,0,0,0,0,10
                FROM Game g JOIN RosterSpot r ON r.teamId=g.homeTeamId AND r.rotationOrder=1;
              INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
                SELECT playerId,1,gameId,'Recovery',2,1 FROM BoxScoreLine;
              INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost) SELECT min(id),1,1,2 FROM FreeAgent;
              INSERT INTO Trade(seasonId) VALUES(1);
              INSERT INTO TradeParticipant(tradeId,teamId,slot) SELECT id,1,1 FROM Trade UNION ALL SELECT id,2,2 FROM Trade;
              INSERT INTO TradeAsset(tradeId,fromTeamId,toTeamId,playerId) SELECT id,1,2,playerId FROM Trade,BoxScoreLine;
              INSERT INTO ExpansionProtection(seasonId,teamId,playerId,slot) SELECT 1,1,playerId,1 FROM BoxScoreLine;
              INSERT INTO ExpansionPick(seasonId,pickNumber,fromTeamId,toTeamId,playerId)
                SELECT 1,1,2,t.id,r.playerId FROM Team t,RosterSpot r WHERE t.abbreviation='SEA' AND r.teamId=2 AND r.rotationOrder=9;|});
      let* before = Api_http.serve ~executable ~db_path ~snapshot_dir () in
      let* checkpoint, original, tables =
        Lwt.finalize
          (fun () ->
            let* checkpoint =
              Api_http.write before ~code:201 "/snapshots"
                (o [ ("reason", s "Before migration") ])
            in
            let original =
              Database.with_db db_path (fun db ->
                  snapshot_dir
                  / Value.text
                      (Database.one db
                         ~params:[ vint (checkpoint $ "auditId") ]
                         "SELECT snapshotFile FROM LeagueTransaction WHERE id=?")
                      "snapshotFile")
            in
            let tables =
              Database.with_db ~read_only:true original (fun db ->
                  let immutable =
                    [
                      "Team";
                      "Player";
                      "OpeningRosterSpot";
                      "HistoricalSeasonStat";
                      "PlayerRating";
                      "DraftClass";
                      "DraftProspect";
                      "LeagueTransaction";
                      "LeagueTransactionTeam";
                      "_migrations";
                    ]
                  in
                  Database.query db
                    "SELECT name FROM sqlite_schema WHERE type='table' AND \
                     name NOT LIKE 'sqlite_%' ORDER BY name"
                  |> List.map (fun row -> Value.text row "name")
                  |> List.filter (fun name -> not (List.mem name immutable))
                  |> List.map (fun name ->
                      ( name,
                        Database.query db
                          (sprintf {|SELECT * FROM "%s" ORDER BY 1|} name) )))
            in
            Lwt.return (checkpoint, original, tables))
          (fun () -> Api_http.stop before)
      in
      let saved_bytes = read_file original in
      let migrations_dir = scratch / "migrations" in
      copy Api_http.migrations migrations_dir;
      let migration = migrations_dir / "99991231000000_checkpoint_fixture" in
      Unix.mkdir migration 0o755;
      write_file
        (migration / "migration.sql")
        ("ALTER TABLE SimSeason ADD COLUMN fixtureFlag INTEGER NOT NULL \
          DEFAULT 0;\n"
       ^ "ALTER TABLE RosterSpot ADD COLUMN fixtureNote TEXT NOT NULL DEFAULT \
          'new';\n"
       ^ "UPDATE RosterSpot SET fixtureNote='migrated' WHERE isStarter=1;\n");
      let* after =
        Api_http.serve ~migrations_dir ~executable ~db_path ~snapshot_dir ()
      in
      Lwt.finalize
        (fun () ->
          let* _ =
            Api_http.write after "/popularity"
              (o [ ("value", i 60); ("reason", s "Later change") ])
          in
          Database.with_db db_path (fun db ->
              Database.exec db
                {|UPDATE RosterSpot SET fixtureNote='later';
                  UPDATE SimSeason SET salaryCap=49, fixtureFlag=1;
                  UPDATE SeasonTeam SET lotteryWeight=1;
                  UPDATE TeamTactics SET pace=1;
                  UPDATE TeamStaff SET quality=6;
                  UPDATE PlayerContract SET salaryCost=2;
                  UPDATE DraftPick SET protectionNotes='later';
                  DELETE FROM Injury;
                  DELETE FROM Game;
                  DELETE FROM PlayoffSeries;
                  DELETE FROM TradeAsset;
                  DELETE FROM Trade;
                  DELETE FROM FreeAgentBid;
                  DELETE FROM FreeAgent;
                  DELETE FROM ExpansionPick;
                  DELETE FROM ExpansionDraft;|};
              List.iter
                (fun (table, records) ->
                  let live =
                    Database.query db
                      (sprintf {|SELECT * FROM "%s" ORDER BY 1|} table)
                  in
                  Expect.check (live <> records)
                    "Expected %s to change after the checkpoint" table)
                tables);
          let files = listing snapshot_dir in
          let checkpoint_path = "/snapshots/" ^ num (checkpoint $ "auditId") in
          let* () =
            Lwt_list.iter_s
              (fun _ ->
                let* detail = Api_http.admin after checkpoint_path in
                same ~what:"recoverable" (b true)
                  (detail $ "snapshot" $ "recoverable");
                Expect.strings ~what:"snapshot files" files
                  (listing snapshot_dir);
                Lwt.return_unit)
              [ 1; 2; 3 ]
          in
          let* detail = Api_http.admin after checkpoint_path in
          let* _ =
            Api_http.write after
              (checkpoint_path ^ "/rollback")
              (o
                 [
                   ("revision", detail $ "revision");
                   ("confirmation", s "ROLLBACK");
                   ("reason", s "Restore the upgraded checkpoint");
                 ])
          in
          Database.with_db db_path (fun db ->
              List.iter
                (fun (table, records) ->
                  let by_row rows =
                    List.sort String.compare (Database.rows_as_strings rows)
                  in
                  let expected =
                    match table with
                    | "RosterSpot" ->
                        List.map
                          (fun row ->
                            Value.set row "fixtureNote"
                              (Value.Text
                                 (if Value.truthy (Value.field row "isStarter")
                                  then "migrated"
                                  else "new")))
                          records
                    | "SimSeason" ->
                        List.map
                          (fun row -> Value.set row "fixtureFlag" (Value.Int 0))
                          records
                    | _ -> records
                  in
                  Expect.strings ~what:table (by_row expected)
                    (by_row
                       (Database.query db
                          (sprintf {|SELECT * FROM "%s"|} table))))
                tables);
          Expect.check
            (read_file original = saved_bytes)
            "Expected the checkpoint file to stay unchanged";
          Lwt.return_unit)
        (fun () -> Api_http.stop after))
    (fun () ->
      remove scratch;
      Lwt.return_unit)

let lineup_protection { api; _ } =
  let get = Api_http.get api and write = Api_http.write api in
  let injury = "Lineup fixture" in
  let* bos = get "/teams/BOS" in
  let bos = list (bos $ "roster") in
  let* lal = get "/teams/LAL" in
  let lal = list (lal $ "roster") in
  Api_http.database api (fun db ->
      phase_to db "REGULAR_SEASON";
      List.iter
        (fun player ->
          Seed.Sql.run db
            ~params:[ vint (player $ "id"); Value.Text injury ]
            {|INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
              SELECT ?,id,?,1,1 FROM SimSeason WHERE startYear=2026|})
        (drop 5 bos @ [ List.hd lal ]));
  let participants =
    l
      (List.map
         (fun team -> o [ ("team", s team); ("signed", b true) ])
         [ "BOS"; "LAL" ])
  in
  let trade incoming =
    o
      [
        ("participants", participants);
        ( "assets",
          l
            [
              o
                [
                  ("playerSlug", List.hd bos $ "slug");
                  ("fromTeam", s "BOS");
                  ("toTeam", s "LAL");
                ];
              o
                [
                  ("playerSlug", incoming $ "slug");
                  ("fromTeam", s "LAL");
                  ("toTeam", s "BOS");
                ];
            ] );
        ("overrideReason", s "Roster override");
      ]
  in
  let* denied = write ~code:409 "/trades/approve" (trade (List.hd lal)) in
  let issue =
    find
      (by "code" (s "LINEUP_UNAVAILABLE"))
      (denied $ "error" $ "details" $ "issues")
  in
  str_is ~what:"team" "BOS" (issue $ "team");
  same ~what:"overridable" (b false) (issue $ "overridable");
  let* released =
    write ~code:409
      ("/players/" ^ slug (List.hd bos) ^ "/release")
      (o [ ("fromTeam", s "BOS"); ("reason", s "Test release") ])
  in
  str_is ~what:"error code" "LINEUP_UNAVAILABLE" (error_code released);
  let* corrected =
    write ~code:409 ~meth:`PATCH "/teams/SEA/roster"
      (o
         [
           ("fromTeam", s "BOS");
           ("playerSlug", List.hd bos $ "slug");
           ("reason", s "Test correction");
         ])
  in
  str_is ~what:"error code" "LINEUP_UNAVAILABLE" (error_code corrected);
  let* approved = write ~code:201 "/trades/approve" (trade (List.nth lal 1)) in
  str_is ~what:"status" "APPROVED" (approved $ "data" $ "status");
  Lwt.return_unit

let dump_mode mode { api; _ } =
  let call = Api_http.call api in
  let directory = Filename.dirname api.db_path in
  Api_http.database api (fun db ->
      Database.exec db
        "CREATE TABLE DumpFixture(data BLOB); INSERT INTO DumpFixture VALUES \
         (zeroblob(16777216))");
  let* stream = Api_http.open_dump api in
  Expect.int ~what:"dump status" 200 stream.head.status;
  let size =
    match
      Option.bind (Fetch.header stream.head "content-length") int_of_string_opt
    with
    | Some size -> size
    | None -> Expect.fail "Expected a numeric content-length"
  in
  ok "a dump larger than the fixture blob" (size > 16777216);
  let* first_chunk = Api_http.read_dump stream in
  ok "a first chunk" (String.length first_chunk > 0);
  let* active = call ~admin:true ~code:429 "/admin/dump" in
  Expect.string ~what:"retry-after" "30" (header active "retry-after");
  let until = Unix.gettimeofday () +. 30.1 in
  let* () =
    if mode = "cancel" then Api_http.close_dump stream
    else
      Lwt.finalize
        (fun () ->
          let* () = Lwt_unix.sleep 17. in
          let rec drain received =
            let* chunk =
              Lwt.catch
                (fun () -> Api_http.read_dump stream)
                (function
                  | Unix.Unix_error _ -> Lwt.return ""
                  | error -> Lwt.reraise error)
            in
            if chunk = "" then Lwt.return received
            else drain (received + String.length chunk)
          in
          let* received = drain (String.length first_chunk) in
          ok "a stalled download to end before its declared length"
            (received < size);
          Lwt.return_unit)
        (fun () -> Api_http.close_dump stream)
  in
  let pattern = Expect.regexp {|^nba-sim-.*\.db$|} in
  Expect.strings ~what:"temporary exports" []
    (List.filter (Expect.matches pattern) (listing directory));
  let* () = Lwt_unix.sleep (Float.max 0. (until -. Unix.gettimeofday ())) in
  let* retry = Api_http.dump api in
  Expect.int ~what:"retry status" 200 retry.status;
  Expect.int ~what:"retry size" size (String.length retry.body);
  let path = directory / "retry.db" in
  write_file path retry.body;
  Database.with_db path (fun db ->
      Expect.string ~what:"quick_check" "ok"
        (Value.text (Database.one db "PRAGMA quick_check") "quick_check"));
  Lwt.return_unit

let infeasible_expansion context =
  let write = Api_http.write context.api in
  let tradable = tradable_of context in
  let asset =
    o
      [
        ("pickId", i tradable.pick_id);
        ("fromTeam", s "BOS");
        ("toTeam", s "LAL");
      ]
  in
  let proposal =
    o
      [
        ( "participants",
          l
            (List.map
               (fun team -> o [ ("team", s team); ("signed", b true) ])
               [ "BOS"; "LAL" ]) );
        ("assets", l [ asset ]);
      ]
  in
  let* () =
    Lwt_list.iter_s
      (fun (partial, field) ->
        let* invalid =
          write ~code:400 "/trades/validate"
            (set [ ("assets", l [ set partial asset ]) ] proposal)
        in
        str_is ~what:"field" field (error_field invalid);
        Lwt.return_unit)
      [
        ([ ("fromTeam", s "bos") ], "assets[0].fromTeam");
        ([ ("toTeam", s "BOS") ], "assets[0]");
        ([ ("unknown", b true) ], "assets[0].unknown");
      ]
  in
  let* preview = write "/trades/validate" proposal in
  let* denial = write ~code:409 "/trades" proposal in
  same ~what:"denial details" preview (denial $ "error" $ "details");
  ok "an INVALID_PHASE issue"
    (exists (by "code" (s "INVALID_PHASE")) (preview $ "issues"));
  let settings body =
    write ~code:409 ~meth:`PATCH "/settings"
      (set body
         (o
            [ ("expectedSeasonYear", i 2026); ("reason", s "Expansion limits") ]))
  in
  let* denied = settings [ ("rosterMax", i 11); ("rosterMin", i 11) ] in
  str_is ~what:"error code" "EXPANSION_INFEASIBLE" (error_code denied);
  let* denied = settings [ ("salaryCap", i 11); ("confirmation", s "CAPS") ] in
  str_is ~what:"error code" "EXPANSION_INFEASIBLE" (error_code denied);
  Api_http.database context.api (fun db ->
      Database.exec db "UPDATE PlayerContract SET salaryCost=2");
  let* denied =
    settings [ ("maxIndividualSalary", i 1); ("confirmation", s "CAPS") ]
  in
  str_is ~what:"error code" "EXPANSION_INFEASIBLE" (error_code denied);
  Lwt.return_unit

let returned_pick context =
  let write = Api_http.write context.api in
  let tradable = tradable_of context in
  Api_http.database context.api (fun db -> phase_to db "DRAFT");
  let trade from_team to_team =
    let* traded =
      write ~code:201 "/trades/approve"
        (o
           [
             ( "participants",
               l
                 (List.map
                    (fun team -> o [ ("team", s team); ("signed", b true) ])
                    [ from_team; to_team ]) );
             ( "assets",
               l
                 [
                   o
                     [
                       ("pickId", i tradable.pick_id);
                       ("fromTeam", s from_team);
                       ("toTeam", s to_team);
                     ];
                 ] );
           ])
    in
    Lwt.return (traded $ "data")
  in
  let* first_trade = trade "BOS" "LAL" in
  let* second_trade = trade "LAL" "NYK" in
  let* third_trade = trade "NYK" "LAL" in
  let revert ?code trade =
    write ?code
      ("/trades/" ^ num (trade $ "id") ^ "/revert")
      (o [ ("reason", s "Restore prior owner") ])
  in
  let* blocked = revert ~code:409 first_trade in
  str_is ~what:"error code" "TRADE_DEPENDENCY" (error_code blocked);
  same ~what:"tradeId" (second_trade $ "id")
    (blocked $ "error" $ "details" $ "tradeId");
  let* _ = revert third_trade in
  let* _ = revert second_trade in
  let* reverted = revert first_trade in
  str_is ~what:"status" "REVERTED" (reverted $ "data" $ "status");
  Lwt.return_unit

let grandfathered_salaries { api; _ } =
  let get = Api_http.get api and write = Api_http.write api in
  Api_http.database api (fun db ->
      Database.exec db
        {|UPDATE SimSeason SET phase='DRAFT',maxIndividualSalary=2 WHERE startYear=2026;
          UPDATE PlayerContract SET startSeasonYear=2027,salaryCost=3
            WHERE playerId=(SELECT id FROM Player WHERE slug='api-fixture-bos-1');|});
  let* team = get "/teams/BOS" in
  let player = find (by "slug" (s "api-fixture-bos-1")) (team $ "roster") in
  int_is ~what:"cap used" 14 (team $ "cap" $ "used");
  int_is ~what:"salaryCost" 0 (player $ "salaryCost");
  same ~what:"activeSalaryCost" null (player $ "activeSalaryCost");
  int_is ~what:"openingSalaryCost" 1 (player $ "openingSalaryCost");
  let* view = get ("/players/" ^ slug player) in
  int_is ~what:"contract salaryCost" 3 (view $ "contract" $ "salaryCost");
  let contract_path = "/players/" ^ slug player ^ "/contract" in
  let* updated =
    write ~meth:`PATCH contract_path
      (o
         [
           ("fromTeam", s "BOS");
           ("salaryCost", i 3);
           ("endSeasonYear", i 2027);
           ("status", s "EXPIRING");
           ("reason", s "Renew existing salary");
         ])
  in
  int_is ~what:"salaryCost" 3 (updated $ "data" $ "salaryCost");
  int_is ~what:"endSeasonYear" 2027 (updated $ "data" $ "endSeasonYear");
  let* () =
    Lwt_list.iter_s
      (fun end_season_year ->
        Lwt.map ignore
          (write ~code:409 ~meth:`PATCH contract_path
             (o
                [
                  ("fromTeam", s "BOS");
                  ("endSeasonYear", end_season_year);
                  ("status", s "ACTIVE");
                  ("reason", s "Extend above limit");
                ])))
      [ i 2028; null ]
  in
  let* denied =
    write ~code:409 ~meth:`PATCH "/settings"
      (o
         [
           ("expectedSeasonYear", i 2026);
           ("rosterMax", i 14);
           ("reason", s "Protect rotation slots");
         ])
  in
  str_is ~what:"error code" "ROTATION_LIMIT" (error_code denied);
  Lwt.return_unit

let legacy_bid_history { api; _ } =
  let admin = Api_http.admin api and write = Api_http.write api in
  Api_http.database api (fun db -> phase_to db "FREE_AGENCY");
  let* agents = admin "/free-agents" in
  let agent =
    find
      (fun row ->
        equal (row $ "player" $ "slug") (s (List.nth Fixture.fixture_players 0)))
      (agents $ "freeAgents")
  in
  Api_http.database api (fun db ->
      Seed.Sql.run db
        ~params:[ vint (agent $ "id") ]
        {|INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost)
          SELECT ?,id,2,1 FROM Team WHERE abbreviation='SEA'|});
  let* denied =
    write ~code:409
      ("/free-agents/" ^ num (agent $ "id") ^ "/bids")
      (o [ ("team", s "SEA"); ("salaryCost", i 1); ("expectedBidRound", i 1) ])
  in
  str_is ~what:"error code" "BID_LIMIT" (error_code denied);
  str_is ~what:"field" "team" (error_field denied);
  Lwt.return_unit

let rehearsal context =
  let api = context.api in
  let get = Api_http.get api and advance = Api_http.advance api in
  let database use = Api_http.database api use in
  let* teams = get "/teams" in
  let* () = expansion api (teams $ "teams") in
  let* proposal = draft_and_trades context in
  let* bos = get "/teams/BOS" in
  int_is ~what:"roster count" 14 (bos $ "cap" $ "rosterCount");
  let* missing = get "/teams/BOS" in
  let roster = list (missing $ "roster") in
  let player = List.hd roster $ "id" in
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint player ]
        "DELETE FROM PlayerContract WHERE playerId=?");
  let blocks_bos () =
    let* denied = advance ~code:409 "DRAFT" in
    ok "BOS blocks the season"
      (exists (equal (s "BOS")) (denied $ "error" $ "details" $ "teams"));
    Lwt.return_unit
  in
  let* () = blocks_bos () in
  database (fun db ->
      Seed.Sql.run db
        ~params:[ vint player; vint (List.hd roster $ "salaryCost") ]
        "INSERT INTO \
         PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES \
         (?,'ACTIVE',?,2026)");
  database (fun db ->
      List.iter
        (fun player ->
          Seed.Sql.run db
            ~params:[ vint (player $ "id") ]
            {|INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
              SELECT ?,id,'Opening lineup fixture',1,1 FROM SimSeason WHERE startYear=2026|})
        (drop 4 roster));
  let* () = blocks_bos () in
  database (fun db ->
      Database.exec db
        "DELETE FROM Injury WHERE description='Opening lineup fixture'");
  let* advanced = advance "DRAFT" in
  str_is ~what:"phase" "REGULAR_SEASON" (advanced $ "data" $ "phase");
  let* () = real_limits api in
  let* expired_slug = edit_teams api in
  engine_flow api proposal expired_slug

let future_denver_first { api; _ } =
  let admin = Api_http.admin api and write = Api_http.write api in
  let id =
    Api_http.database api (fun db ->
        Database.exec db
          "UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason \
           WHERE startYear=2027); UPDATE SimSeason SET phase='DRAFT' WHERE \
           startYear=2027";
        Value.int
          (Database.one db
             {|SELECT d.id FROM DraftPick d JOIN Team t ON t.id=d.originalTeamId
               WHERE t.abbreviation='DEN' AND d.draftYear=2028 AND d.round=1 AND d.status='UNRESOLVED'|})
          "id")
  in
  let* before = admin "/draft" in
  let route = "/draft/picks/" ^ string_of_int id in
  let* _ =
    write ~code:409 ~meth:`PATCH route
      (o
         [
           ("status", s "FORFEITED");
           ("expectedStatus", s "UNRESOLVED");
           ("reason", s "Future pass");
         ])
  in
  let* result =
    write ~meth:`PATCH route
      (o
         [
           ("status", s "AVAILABLE");
           ("expectedStatus", s "UNRESOLVED");
           ("ownerTeam", s "DEN");
           ("reason", s "Prior obligation conveyed");
         ])
  in
  str_is ~what:"ownerTeam" "DEN" (result $ "data" $ "ownerTeam");
  let* _ =
    write ~code:404 (route ^ "/select")
      (o [ ("prospectId", i 1); ("expectedOwnerTeam", s "DEN") ])
  in
  let* _ =
    write ~code:201 "/trades/approve"
      (o
         [
           ( "participants",
             l
               (List.map
                  (fun team -> o [ ("team", s team); ("signed", b true) ])
                  [ "DEN"; "BOS" ]) );
           ( "assets",
             l
               [
                 o
                   [
                     ("pickId", i id); ("fromTeam", s "DEN"); ("toTeam", s "BOS");
                   ];
               ] );
         ])
  in
  let* after = admin "/draft" in
  same ~what:"draft" before after;
  Lwt.return_unit

let offseason_eligibility { api; _ } =
  let get = Api_http.get api and write = Api_http.write api in
  Api_http.database api (fun db -> phase_to db "OFFSEASON");
  let slug_c = s (List.nth Fixture.fixture_players 2) in
  let* announced =
    write ~code:201 "/free-agents" (o [ ("playerSlug", slug_c) ])
  in
  let* listing =
    write ~code:201 "/free-agents"
      (o [ ("playerSlug", slug_c); ("allowedTeams", strs [ "SEA" ]) ])
  in
  same ~what:"listing id" (listing $ "data" $ "id") (announced $ "data" $ "id");
  let* agents = get "/free-agents" in
  same ~what:"allowedTeams" (strs [ "SEA" ])
    (find (by "id" (listing $ "data" $ "id")) (agents $ "freeAgents")
    $ "allowedTeams");
  let route = "/free-agents/" ^ num (listing $ "data" $ "id") in
  let* _ =
    write ~code:409 (route ^ "/bids")
      (o [ ("expectedBidRound", i 2); ("team", s "SEA"); ("salaryCost", i 1) ])
  in
  let* _ = write ~code:409 (route ^ "/award") (o [ ("bidId", i 1) ]) in
  Lwt.return_unit

let competing_offers constraint_name { api; _ } =
  let admin = Api_http.admin api and get = Api_http.get api in
  let write = Api_http.write api in
  Api_http.database api (fun db ->
      Database.exec db
        (sprintf
           {|UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026;
             DELETE FROM RosterSpot WHERE teamId=1 AND rotationOrder=15;
             DELETE FROM FreeAgentAllowedTeam;
             UPDATE SimSeason SET salaryCap=%d;
             UPDATE LeagueSettings SET rosterMax=%d;|}
           (if constraint_name = "salaryCap" then 18 else 45)
           (if constraint_name = "rosterMax" then 15 else 16)));
  let* agents = admin "/free-agents" in
  let a = nth (agents $ "freeAgents") 0
  and b_agent = nth (agents $ "freeAgents") 1 in
  let bid agent team =
    let* placed =
      write ~code:201
        ("/free-agents/" ^ num (agent $ "id") ^ "/bids")
        (o [ ("expectedBidRound", i 1); ("team", s team); ("salaryCost", i 3) ])
    in
    Lwt.return (placed $ "data")
  in
  let award agent ?code placed =
    write ?code
      ("/free-agents/" ^ num (agent $ "id") ^ "/award")
      (o [ ("bidId", placed $ "id") ])
  in
  let* prior = bid a "BOS" in
  let* stale = bid b_agent "BOS" in
  let* alternate = bid b_agent "LVJ" in
  same ~what:"valid" (b true) (stale $ "valid");
  let* _ = award a prior in
  let listing () =
    let* agents = admin "/free-agents" in
    Lwt.return (find (by "id" (b_agent $ "id")) (agents $ "freeAgents"))
  in
  let* before = listing () in
  same ~what:"valid" (b false) (first (before $ "bids") $ "valid");
  let* denied = award b_agent ~code:409 stale in
  str_is ~what:"error code" "BID_UNAVAILABLE" (error_code denied);
  let* current = listing () in
  same ~what:"listing" before current;
  let player_path = "/players/" ^ str (b_agent $ "player" $ "slug") in
  let* player = get player_path in
  same ~what:"contract" null (player $ "contract");
  let* _ = award b_agent alternate in
  let* current = listing () in
  same ~what:"statuses"
    (strs [ "REJECTED"; "APPROVED" ])
    (l (map (fun e -> e $ "status") (current $ "bids")));
  let* player = get player_path in
  int_is ~what:"salaryCost" 3 (player $ "contract" $ "salaryCost");
  let* team = get "/teams/LVJ" in
  int_is ~what:"cap used" 3 (team $ "cap" $ "used");
  same ~what:"slug"
    (b_agent $ "player" $ "slug")
    (first (team $ "roster") $ "slug");
  Lwt.return_unit

let tests =
  [
    ( "Serve the migrated production seed",
      fun () -> run_case ~synthetic:false production_seed );
    ( "Apply HTTP authentication and public rate limits",
      fun () -> run_case auth_and_public_limits );
    ( "Validate HTTP contracts, audit changes, recover snapshots and export \
       SQLite",
      fun () -> run_case public_and_recovery );
    ( "Follow popularity history past the old offset limit",
      fun () -> run_case popularity_offsets );
    ( "Restore all mutable tables across an added-column migration",
      added_column_migration );
    ( "Safely undo an expansion pick after snapshot rescue",
      fun () ->
        run_case (fun { api; _ } ->
            let* teams = Api_http.get api "/teams" in
            expansion ~recovery:true api (teams $ "teams")) );
    ( "Negotiate and reopen free-agent listings within one bid allowance",
      fun () ->
        run_case (fun { api; _ } ->
            let* _ =
              Api_http.write api ~code:409 "/free-agents"
                (o [ ("playerSlug", s (List.nth Fixture.fixture_players 2)) ])
            in
            Api_http.database api (fun db -> phase_to db "FREE_AGENCY");
            free_agency api) );
    ( "Protect playable lineups even when an override or roster correction is \
       requested",
      fun () -> run_case lineup_protection );
    ( "Release SQLite exports after cancellation and report stalled downloads \
       as incomplete",
      fun () ->
        Lwt.join [ run_case (dump_mode "cancel"); run_case (dump_mode "stall") ]
    );
    ( "Reject infeasible expansion settings and trade submissions",
      fun () -> run_case infeasible_expansion );
    ( "Reject trade reversal when the pick moved away and came back",
      fun () -> run_case returned_pick );
    ( "Separate roster cap charges from inactive contracts and preserve \
       grandfathered salaries",
      fun () -> run_case grandfathered_salaries );
    ( "Reject a legacy bid history containing only attempt two",
      fun () -> run_case legacy_bid_history );
    ( "Rehearse draft, trades, regular season, postseason and rollover over HTTP",
      fun () -> run_case rehearsal );
    ( "Validate team changes atomically and reject stale or redundant edits",
      fun () -> run_case (fun { api; _ } -> Team_edits.team_edits api) );
    ( "Allow a complete temporary over-limit roster",
      fun () -> run_case (fun { api; _ } -> Team_edits.oversized_roster api) );
    ( "Settle and trade a future Denver first without changing the current clock",
      fun () -> run_case ~synthetic:false future_denver_first );
    ( "Publish offseason eligibility before accepting bids",
      fun () -> run_case offseason_eligibility );
  ]
  @ List.map
      (fun constraint_name ->
        ( "Recheck " ^ constraint_name ^ " before awarding competing offers",
          fun () -> run_case (competing_offers constraint_name) ))
      [ "salaryCap"; "rosterMax" ]
  @ [
      ( "Rank published games and qualify players using regular season minutes",
        fun () -> run_case (fun { api; _ } -> Game_reads.published_games api) );
    ]

let describe = function
  | Expect.Failed message -> message
  | Yojson.Safe.Util.Type_error (message, value) -> message ^ ": " ^ show value
  | error -> Printexc.to_string error

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let started = Unix.gettimeofday () in
  let passed, failed =
    Lwt_main.run
      (Lwt_list.fold_left_s
         (fun (passed, failed) (name, run) ->
           let start = Unix.gettimeofday () in
           let* outcome =
             Lwt.catch
               (fun () -> Lwt.map (fun () -> None) (run ()))
               (fun error -> Lwt.return (Some (describe error)))
           in
           let elapsed = (Unix.gettimeofday () -. start) *. 1000. in
           match outcome with
           | None ->
               Printf.printf "✔ %s (%.2fms)\n%!" name elapsed;
               Lwt.return (passed + 1, failed)
           | Some message ->
               Printf.printf "✖ %s (%.2fms)\n  %s\n%!" name elapsed message;
               Lwt.return (passed, failed + 1))
         (0, 0) tests)
  in
  Printf.printf "ℹ tests %d\nℹ pass %d\nℹ fail %d\nℹ duration_ms %.2f\n%!"
    (passed + failed) passed failed
    ((Unix.gettimeofday () -. started) *. 1000.);
  exit (if failed > 0 then 1 else 0)
