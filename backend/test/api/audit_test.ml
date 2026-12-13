open Lwt.Syntax
open Harness
module Value = Seed.Value
module J = Yojson.Safe.Util

let absolute path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let seed, executable =
  match Sys.argv with
  | [| _; seed; executable |] -> (absolute seed, absolute executable)
  | _ ->
      prerr_endline "Usage: audit_test SEED_DB EXECUTABLE";
      exit 2

let token = "api-audit-test-only-local-fixture"
let migrations = absolute "backend/migrations"
let ( / ) = Filename.concat
let set key value = (key, Some value)
let ( |. ) json key = J.member key json
let str json = J.to_string json
let int json = J.to_int json
let list json = J.to_list json
let num json = J.to_number json
let at index json = List.nth (list json) index
let last json = List.nth (list json) (List.length (list json) - 1)
let length json = List.length (list json)

let truthy = function
  | `Null | `Bool false | `Int 0 | `String "" -> false
  | _ -> true

let scalar = function
  | `Int value -> string_of_int value
  | `String value -> value
  | json -> Expect.fail "Expected a scalar, got %s" (Yojson.Safe.to_string json)

let obj fields : Yojson.Safe.t = `Assoc fields

let merge (base : Yojson.Safe.t) (patch : Yojson.Safe.t) =
  match (base, patch) with
  | `Assoc base, `Assoc patch ->
      `Assoc
        (List.map
           (fun (key, value) ->
             (key, Option.value (List.assoc_opt key patch) ~default:value))
           base
        @ List.filter (fun (key, _) -> not (List.mem_assoc key base)) patch)
  | _ -> Expect.fail "Expected objects to merge"

let same ?(what = "JSON") expected actual =
  if not (Yojson.Safe.equal expected actual) then
    Expect.fail "Expected %s %s, got %s" what
      (Yojson.Safe.to_string expected)
      (Yojson.Safe.to_string actual)

let rec temporary_directory prefix =
  let path =
    Filename.get_temp_dir_name ()
    / Printf.sprintf "%s%06x" prefix (Random.bits () land 0xffffff)
  in
  match Unix.mkdir path 0o700 with
  | () -> path
  | exception Unix.Unix_error (Unix.EEXIST, _, _) -> temporary_directory prefix

let rec remove path =
  match Unix.lstat path with
  | { Unix.st_kind = Unix.S_DIR; _ } ->
      Array.iter (fun name -> remove (path / name)) (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()

type reply = {
  value : Yojson.Safe.t;
  headers : (string * string) list;
  size : int;
}

type context = {
  request :
    ?status:int ->
    ?body:string ->
    ?chunks:string list ->
    ?meth:Cohttp.Code.meth ->
    ?headers:(string * string) list ->
    ?admin:bool ->
    string ->
    reply Lwt.t;
  get : ?status:int -> string -> Yojson.Safe.t Lwt.t;
  write :
    ?status:int ->
    ?meth:Cohttp.Code.meth ->
    ?body:Yojson.Safe.t ->
    string ->
    Yojson.Safe.t Lwt.t;
  api : string;
  snapshots : string;
  fixture : Fixture.t option;
  database : 'a. (Sqlite3.db -> 'a) -> 'a;
}

let tests : (string * (unit -> unit Lwt.t)) list ref = ref []
let test name run = tests := !tests @ [ (name, run) ]

let rehearsal ?(synthetic = true) ?(empty = false) name run =
  test name (fun () ->
      let dir = temporary_directory "nba-api-audit-" in
      let db = dir / "league.db" in
      let snapshots = dir / "snapshots" in
      let fixture =
        if empty then None else Fixture.prepare ~synthetic seed db
      in
      let* server =
        Server.launch executable
          [
            set "ADMIN_TOKEN" token;
            set "CREDENTIALS_DIRECTORY" "";
            set "APP_ENV" "development";
            set "BIND_ADDRESS" "127.0.0.1";
            set "DB_PATH" db;
            set "MIGRATIONS_DIR" migrations;
            set "SNAPSHOT_DIR" snapshots;
            set "REQUEST_LOG" "0";
          ]
      in
      let api = server.origin ^ "/api" in
      let request ?(status = 200) ?body ?chunks ?meth ?(headers = []) ?admin
          path =
        let admin =
          Option.value admin ~default:(String.starts_with ~prefix:"/admin" path)
        in
        let meth =
          match meth with
          | Some meth -> meth
          | None -> if body = None && chunks = None then `GET else `POST
        in
        let base =
          (if admin then [ ("authorization", "Bearer " ^ token) ] else [])
          @ [ ("content-type", "application/json") ]
        in
        let headers =
          List.fold_left
            (fun acc (key, value) ->
              let key = String.lowercase_ascii key in
              List.remove_assoc key acc @ [ (key, value) ])
            base headers
        in
        let* response =
          Fetch.request ~meth ~headers ?body ?chunks ~timeout:10. (api ^ path)
        in
        let text = response.body in
        Expect.check
          (String.is_valid_utf_8 text)
          "%s returned invalid UTF-8" path;
        if response.status <> status then
          Expect.fail "Expected %d for %s, got %d %s" status path
            response.status
            (String.sub text 0 (min 300 (String.length text)));
        if admin || status >= 400 then
          Expect.string_opt
            ~what:("cache control of " ^ path)
            (Some "private, no-store")
            (Fetch.header response "cache-control");
        Lwt.return
          {
            value = (if text = "" then `Null else Fetch.json response);
            headers = response.headers;
            size = String.length text;
          }
      in
      let get ?status path =
        Lwt.map (fun reply -> reply.value) (request ?status path)
      in
      let write ?status ?meth ?(body = obj []) path =
        Lwt.map
          (fun reply -> reply.value)
          (request ?status ?meth
             ~body:(Yojson.Safe.to_string body)
             ("/admin" ^ path))
      in
      let database use = Database.with_db db use in
      Lwt.finalize
        (fun () ->
          Lwt.catch
            (fun () ->
              run { request; get; write; api; snapshots; fixture; database })
            (fun error ->
              prerr_endline (Server.log server);
              Lwt.reraise error))
        (fun () ->
          let* _ = Server.stop server in
          remove dir;
          Lwt.return_unit))

let () =
  rehearsal "Reject malformed writes and protect every admin method"
    (fun { request; get; _ } ->
      let* () =
        Lwt_list.iter_s
          (fun (meth, path) ->
            let* result =
              request ~meth ~admin:false ~status:401
                ("/admin" ^ path ^ "?unexpected=1")
            in
            Expect.string_opt (Some "Bearer")
              (List.assoc_opt "www-authenticate" result.headers);
            Lwt.return_unit)
          [
            (`POST, "/popularity");
            (`PUT, "/teams/SEA/tactics");
            (`PATCH, "/settings");
            (`GET, "/dump");
          ]
      in
      let* _ =
        request
          ~headers:[ ("Authorization", "bearer   " ^ token) ]
          "/admin/overview"
      in
      let* _ =
        request ~status:401
          ~headers:
            [ ("Authorization", "Bearer " ^ String.uppercase_ascii token) ]
          "/admin/overview"
      in
      let* _ = get ~status:400 "/health?%FF=1" in
      let* _ = get ~status:400 "/players?q=%FF" in
      let* bad = get ~status:400 "/players/bad!" in
      Expect.string "slug" (bad |. "error" |. "details" |. "field" |> str);
      let path = "/admin/popularity" in
      let reason value =
        Yojson.Safe.to_string
          (obj [ ("reason", `String value); ("value", `Int 51) ])
      in
      let* () =
        Lwt_list.iter_s
          (fun body ->
            let* result = request ~body ~status:400 path in
            Expect.string "INVALID_REQUEST"
              (result.value |. "error" |. "code" |> str);
            Lwt.return_unit)
          [
            {|{value:51,"reason":"test"}|};
            {|/*test*/{"value":51,"reason":"ok"}|};
            "{\"value\":51,\"reason\":\"a\nb\"}";
            {|{"value":51,"reason":"\udc00"}|};
            {|{"\udc00":"test"}|};
            {|{"value":51,"reason":"|} ^ "\xff" ^ {|"}|};
            reason "\u{3000}";
            reason "\u{a0}";
            reason "x\000y";
          ]
      in
      let* duplicate =
        request ~body:{|{"value":51,"value":52,"reason":"ok"}|} ~status:400 path
      in
      Expect.string "value"
        (duplicate.value |. "error" |. "details" |. "field" |> str);
      let exact = {|{"value":51,"reason":"🏀"}|} in
      let padded = exact ^ String.make (65536 - String.length exact) ' ' in
      let* too_large = request ~body:(padded ^ " ") ~status:413 path in
      Expect.string "PAYLOAD_TOO_LARGE"
        (too_large.value |. "error" |. "code" |> str);
      let* streamed = request ~chunks:[ padded; " " ] ~status:413 path in
      Expect.string "PAYLOAD_TOO_LARGE"
        (streamed.value |. "error" |. "code" |> str);
      let* audit = get "/admin/audit" in
      same (`List []) (audit |. "entries");
      let* status = get "/status" in
      Expect.int ~what:"popularity" 50 (status |. "popularity" |> int);
      let* _ = request ~body:padded path in
      let* popularity = get "/popularity" in
      Expect.string "🏀" (popularity |. "history" |> at 0 |. "reason" |> str);
      Lwt.return_unit);

  test "Production and network startup enforce the deployment token alphabet"
    (fun () ->
      let dir = temporary_directory "nba-api-auth-" in
      Lwt.finalize
        (fun () ->
          Lwt_list.iter_s
            (fun address ->
              Lwt_list.iter_s
                (fun value ->
                  let* server =
                    Server.spawn executable
                      [
                        set "BIND_ADDRESS" address;
                        set "ADMIN_TOKEN" value;
                        set "CREDENTIALS_DIRECTORY" "";
                        set "DB_PATH" (dir / "db");
                        set "MIGRATIONS_DIR" migrations;
                        set "APP_ENV"
                          (if address = "0.0.0.0" then "development"
                           else "production");
                      ]
                  in
                  Lwt.finalize
                    (fun () ->
                      let* status = Server.wait_for_exit server 5. in
                      Expect.check
                        (status = Some (Unix.WEXITED 1))
                        "Expected exit 1:\n%s" (Server.log server);
                      Expect.matching ~what:"startup log"
                        (Expect.regexp "32 .*URL-safe ASCII")
                        (Server.log server);
                      Lwt.return_unit)
                    (fun () -> Lwt.map ignore (Server.stop server)))
                [
                  "weak";
                  String.concat "" (List.init 8 (fun _ -> "🏀"));
                  token ^ " space";
                  token ^ "\nline";
                ])
            [ "0.0.0.0"; "127.0.0.1" ])
        (fun () ->
          remove dir;
          Lwt.return_unit));

  rehearsal "Keep validators and HEAD framing consistent on the wire"
    (fun { request; get; api; _ } ->
      let* teams = request "/teams" in
      let etag = Option.get (List.assoc_opt "etag" teams.headers) in
      let* _ = request ~headers:[ ("If-None-Match", {|"a,*,b"|}) ] "/teams" in
      let* () =
        Lwt_list.iter_s
          (fun condition ->
            let* empty =
              request
                ~headers:[ ("If-None-Match", condition) ]
                ~status:304 "/teams"
            in
            Expect.int ~what:"304 body length" 0 empty.size;
            Expect.string_opt ~what:"304 content length"
              (Some (string_of_int teams.size))
              (List.assoc_opt "content-length" empty.headers);
            Lwt.return_unit)
          [ "*"; {|"a,b", W/|} ^ etag ]
      in
      let* by_year = get "/draft?year=2027" in
      Expect.int ~what:"draft year" 2027 (by_year |. "year" |> int);
      let* by_season = get "/draft?season=2027" in
      same by_year by_season;
      let origin =
        String.sub api 0 (String.length api - String.length "/api")
      in
      Lwt_list.iter_s
        (fun (path, status) ->
          let* response =
            Fetch.raw ~meth:"HEAD" ~timeout:3. origin ("/api/" ^ path)
          in
          Expect.check
            (String.starts_with
               ~prefix:(Printf.sprintf "HTTP/1.1 %d" status)
               response)
            "Unexpected HEAD response: %s" response;
          Expect.matching ~what:"HEAD response"
            (Expect.regexp ~caseless:true {|content-length: [1-9]\d*|})
            response;
          let stop, _ = Fetch.parse_head response in
          Expect.string ~what:"HEAD body" ""
            (String.sub response (stop + 4) (String.length response - stop - 4));
          Lwt.return_unit)
        [ ("teams", 405); ("missing", 404); ("admin/overview", 401) ]);

  rehearsal ~empty:true
    "Unseeded lists and opening expansion return uncached errors"
    (fun { get; database; _ } ->
      let* () =
        Lwt_list.iter_s
          (fun path -> Lwt.map ignore (get ~status:503 path))
          [ "/players"; "/teams"; "/admin/expansion" ]
      in
      database (fun db ->
          Seed.Sql.run db ~params:[ Value.Text seed ]
            "ATTACH DATABASE ? AS opening";
          Database.exec db "BEGIN; PRAGMA defer_foreign_keys=ON";
          List.iter
            (fun name ->
              Database.exec db
                (Printf.sprintf "INSERT INTO %s SELECT * FROM opening.%s" name
                   name))
            [
              "Team"; "Player"; "SimSeason"; "LeagueSettings"; "ExpansionDraft";
            ];
          Database.exec db "COMMIT");
      let* players = get "/players" in
      Expect.check (length (players |. "players") > 0) "Expected players";
      let* teams = get "/teams" in
      Expect.int ~what:"teams" 32 (length (teams |. "teams"));
      let* expansion = get "/admin/expansion" in
      Expect.int ~what:"expansion season" 2026 (expansion |. "seasonYear" |> int);
      Lwt.return_unit);

  rehearsal "Lock, pick and undo preserve a feasible expansion board"
    (fun { get; write; database; _ } ->
      let board () = get "/admin/expansion" in
      let pick ?status draft player =
        write ?status "/expansion/picks"
          ~body:
            (obj
               [
                 ("playerSlug", player |. "slug");
                 ("team", draft |. "onTheClock");
               ])
      in
      let find predicate draft =
        match List.find_opt predicate (list (draft |. "available")) with
        | Some player -> player
        | None -> Expect.fail "No available player matches"
      in
      let* _ = write ~status:409 "/expansion/coin-toss" in
      let* current = board () in
      same `Null (current |. "onTheClock");
      same `Null (current |. "firstTeam");
      let* audit = get "/admin/audit" in
      same (`List []) (audit |. "entries");
      let save ?status slugs =
        write ?status ~meth:`PUT "/expansion/protections/ATL"
          ~body:
            (obj
               [
                 ( "playerSlugs",
                   `List (List.map (fun slug -> `String slug) slugs) );
               ])
      in
      let* team = get "/teams/ATL" in
      let slugs =
        List.map
          (fun player -> player |. "slug" |> str)
          (list (team |. "roster"))
      in
      let first n = List.filteri (fun index _ -> index < n) slugs in
      let* () =
        Lwt_list.iter_s
          (fun values ->
            let* result = save ~status:400 values in
            Expect.string "playerSlugs"
              (result |. "error" |. "details" |. "field" |> str);
            Lwt.return_unit)
          [ first 7; first 9; List.init 8 (fun _ -> List.hd slugs) ]
      in
      let* saved = save (first 8) in
      let* _ = save ~status:409 (first 8) in
      let* audit = get "/admin/audit" in
      same (saved |. "auditId") (audit |. "entries" |> at 0 |. "id");
      database (fun db ->
          Database.exec db
            {|INSERT OR IGNORE INTO ExpansionProtection(seasonId, teamId, playerId, slot)
                SELECT currentSeasonId,teamId,playerId,rotationOrder FROM RosterSpot, LeagueSettings WHERE rotationOrder<=8;
              UPDATE PlayerContract SET salaryCost=2 WHERE playerId IN (SELECT playerId FROM RosterSpot
                JOIN Team ON Team.id=teamId WHERE abbreviation='ATL' AND rotationOrder>8);|});
      let limits ?status values =
        write ?status ~meth:`PATCH "/settings"
          ~body:
            (obj
               ([
                  ("expectedSeasonYear", `Int 2026);
                  ("confirmation", `String "CAPS");
                  ("reason", `String "Test expansion");
                ]
               @ values))
      in
      let* _ = limits [ ("maxIndividualSalary", `Int 1) ] in
      let* locked = write ~status:409 "/expansion/lock" in
      same (`List [ `String "ATL" ]) (locked |. "error" |. "details" |. "teams");
      let* current = board () in
      Expect.check
        (not
           (List.exists
              (fun player ->
                Yojson.Safe.equal (player |. "team") (`String "ATL"))
              (list (current |. "available"))))
        "Expected ATL players to be unavailable";
      let* _ =
        limits [ ("maxIndividualSalary", `Int 2); ("salaryCap", `Int 12) ]
      in
      let* _ = write "/expansion/lock" in
      let* _ = limits ~status:409 [ ("maxIndividualSalary", `Int 1) ] in
      let* toss = write "/expansion/coin-toss" in
      let draft = toss |. "data" in
      let* audit = get "/admin/audit" in
      let* _ =
        pick ~status:409 draft
          (find
             (fun player ->
               Yojson.Safe.equal (player |. "team") (`String "ATL"))
             draft)
      in
      let* current = board () in
      same draft current;
      let* audit_after = get "/admin/audit" in
      same audit audit_after;
      let* atl = get "/teams/ATL" in
      Expect.int ~what:"ATL roster" 15 (length (atl |. "roster"));
      let* first_team = get ("/teams/" ^ str (draft |. "firstTeam")) in
      Expect.int ~what:"first expansion roster" 0
        (length (first_team |. "roster"));
      let cheap player = Yojson.Safe.equal (player |. "salaryCost") (`Int 1) in
      let pick_cheap draft =
        let* result = pick ~status:201 draft (find cheap draft) in
        Lwt.return (result |. "data")
      in
      let* draft = pick_cheap draft in
      let* draft = pick_cheap draft in
      let expected_pick_id = draft |. "picks" |> last |. "id" in
      let* _ =
        write "/expansion/picks/undo"
          ~body:(obj [ ("expectedPickId", expected_pick_id) ])
      in
      let* _ =
        write ~status:409 "/expansion/picks/undo"
          ~body:(obj [ ("expectedPickId", expected_pick_id) ])
      in
      let* draft = board () in
      Expect.int ~what:"picks" 1 (length (draft |. "picks"));
      let rec fill draft =
        if length (draft |. "picks") < 24 then
          let* draft = pick_cheap draft in
          fill draft
        else Lwt.return draft
      in
      let* draft = fill draft in
      let* _ = limits [ ("salaryCap", `Int 11); ("rosterMin", `Int 11) ] in
      let* _ =
        write ~status:409 "/expansion/picks/undo"
          ~body:(obj [ ("expectedPickId", draft |. "picks" |> last |. "id") ])
      in
      let* current = board () in
      Expect.int ~what:"picks" 24 (length (current |. "picks"));
      Lwt.return_unit);

  rehearsal
    "Draft selections, undo and unsigned classes follow the live player pool"
    (fun { get; write; database; _ } ->
      database (fun db ->
          Database.exec db
            {|UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2027);
              UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2027;
              UPDATE DraftPick SET pickNumber=1 WHERE draftYear=2027 AND round=1 AND originalTeamId=(SELECT id FROM Team WHERE abbreviation='SEA');|});
      let* draft = get "/admin/draft" in
      let first = draft |. "prospects" |> at 0 in
      let prospect_id = first |. "id"
      and slug = first |. "player" |. "slug" |> str in
      let profile () = get ("/players/" ^ slug) in
      let pool name =
        let* page = get ("/players?q=" ^ slug ^ "&pool=" ^ name) in
        Lwt.return
          (List.exists
             (fun player -> Yojson.Safe.equal (player |. "slug") (`String slug))
             (list (page |. "players")))
      in
      let expect_pool name expected =
        let* found = pool name in
        Expect.check (found = expected) "Expected %s in pool %s: %b" slug name
          expected;
        Lwt.return_unit
      in
      let clock = scalar (draft |. "onTheClock") in
      let* () = expect_pool "PROSPECT" true in
      let* _ =
        write
          ("/draft/picks/" ^ clock ^ "/select")
          ~body:
            (obj
               [
                 ("prospectId", prospect_id);
                 ("expectedOwnerTeam", `String "SEA");
               ])
      in
      let* () = expect_pool "ROSTER" true in
      let* () = expect_pool "PROSPECT" false in
      let* player = profile () in
      Expect.int ~what:"draft year" 2027 (player |. "bio" |. "draftYear" |> int);
      Expect.int ~what:"draft pick" 1
        (player |. "bio" |. "draftPickNumber" |> int);
      let* _ = write "/draft/picks/undo" in
      let* player = profile () in
      same `Null (player |. "bio" |. "draftYear");
      same `Null (player |. "bio" |. "draftPickNumber");
      let* () = expect_pool "PROSPECT" true in
      let* _ =
        write ~meth:`PATCH ("/draft/picks/" ^ clock)
          ~body:
            (obj
               [
                 ("status", `String "FORFEITED");
                 ("expectedStatus", `String "AVAILABLE");
                 ("expectedOwnerTeam", `String "SEA");
                 ("reason", `String "Pass");
               ])
      in
      database (fun db ->
          Database.exec db
            {|UPDATE DraftPick SET status='FORFEITED' WHERE draftYear=2027;
              UPDATE DraftProspect SET draftYear=2028 WHERE draftYear=2027 AND scoutingRank=64;|});
      let advance year =
        obj
          [
            ("expectedPhase", `String "DRAFT");
            ("expectedSeasonYear", `Int year);
            ("confirmation", `String "ADVANCE");
          ]
      in
      let* _ = write ~status:409 "/phase/advance" ~body:(advance 2026) in
      let* _ = write "/phase/advance" ~body:(advance 2027) in
      let* () = expect_pool "PROSPECT" false in
      let* classes = get "/draft?year=2027" in
      Expect.check
        (List.exists
           (fun prospect -> Yojson.Safe.equal (prospect |. "id") prospect_id)
           (list (classes |. "prospects")))
        "Expected the prospect in the 2027 class";
      let listing slug = obj [ ("playerSlug", `String slug) ] in
      let* _ =
        write ~status:409 "/free-agents"
          ~body:
            (listing
               (draft |. "prospects" |> last |. "player" |. "slug" |> str))
      in
      let* _ =
        write ~status:201 "/free-agents"
          ~body:(listing "api-fixture-prospect-2026-1")
      in
      let* created = write ~status:201 "/free-agents" ~body:(listing slug) in
      let agent = created |. "data" in
      let* () = expect_pool "FREE_AGENT" true in
      let path = "/free-agents/" ^ scalar (agent |. "id") in
      let offer team salary =
        obj
          [
            ("expectedBidRound", `Int 1);
            ("team", `String team);
            ("salaryCost", `Int salary);
          ]
      in
      let* bid = write ~status:201 (path ^ "/bids") ~body:(offer "SEA" 1) in
      let bid = bid |. "data" in
      let* competing =
        write ~status:201 (path ^ "/bids") ~body:(offer "LVJ" 1)
      in
      let competing = competing |. "data" in
      let* rejected =
        write (path ^ "/reject")
          ~body:
            (obj
               [ ("bidId", competing |. "id"); ("reason", `String "Declined") ])
      in
      Expect.string "REJECTED" (rejected |. "data" |. "status" |> str);
      Expect.check
        (truthy (rejected |. "data" |. "decidedAt"))
        "Expected decidedAt";
      same (`Bool false) (rejected |. "data" |. "valid");
      let* _ =
        write ~status:409 (path ^ "/reject")
          ~body:(obj [ ("bidId", competing |. "id") ])
      in
      let* _ =
        write ~status:409 (path ^ "/award")
          ~body:(obj [ ("bidId", competing |. "id") ])
      in
      let* retry = write ~status:201 (path ^ "/bids") ~body:(offer "LVJ" 2) in
      Expect.int ~what:"attempt" 2 (retry |. "data" |. "attempt" |> int);
      let* agents = get "/admin/free-agents" in
      let listing =
        List.find
          (fun entry -> Yojson.Safe.equal (entry |. "id") (agent |. "id"))
          (list (agents |. "freeAgents"))
      in
      let original =
        List.find
          (fun entry -> Yojson.Safe.equal (entry |. "id") (bid |. "id"))
          (list (listing |. "bids"))
      in
      Expect.string "PENDING" (original |. "status" |> str);
      let* transactions = get "/transactions" in
      Expect.check
        (not
           (List.exists
              (fun entry ->
                Yojson.Safe.equal (entry |. "id") (rejected |. "auditId"))
              (list (transactions |. "transactions"))))
        "Expected the rejection to stay out of the public feed";
      let* _ = write (path ^ "/award") ~body:(obj [ ("bidId", bid |. "id") ]) in
      let* () = expect_pool "ROSTER" true in
      let* () = expect_pool "FREE_AGENT" false in
      let* _ =
        write
          ("/players/" ^ slug ^ "/release")
          ~body:
            (obj [ ("fromTeam", `String "SEA"); ("reason", `String "Reopen") ])
      in
      expect_pool "FREE_AGENT" true);

  rehearsal ~synthetic:false
    "Page each player pool once and match secondary positions and display names"
    (fun { get; database; _ } ->
      let ids = Hashtbl.create 1024 in
      let* () =
        Lwt_list.iter_s
          (fun pool ->
            let rec page offset =
              let* result =
                get
                  (Printf.sprintf "/players?pool=%s&limit=37&offset=%d" pool
                     offset)
              in
              List.iter
                (fun player ->
                  let id = player |. "id" |> int in
                  Expect.check
                    (not (Hashtbl.mem ids id))
                    "Player %d appeared twice" id;
                  let membership =
                    match pool with
                    | "ROSTER" -> "team"
                    | "FREE_AGENT" -> "freeAgent"
                    | _ -> "prospect"
                  in
                  Expect.check
                    (truthy (player |. membership))
                    "Player %d lacks %s" id membership;
                  Hashtbl.replace ids id ())
                (list (result |. "players"));
              match result |. "nextOffset" with
              | `Null -> Lwt.return_unit
              | next -> page (int next)
            in
            page 0)
          [ "ROSTER"; "FREE_AGENT"; "PROSPECT" ]
      in
      let total =
        database (fun db ->
            Value.int (Database.one db "SELECT COUNT(*) AS n FROM Player") "n")
      in
      Expect.int ~what:"paged players" total (Hashtbl.length ids);
      let secondary =
        database (fun db ->
            Database.one db
              {|SELECT p.slug,t.abbreviation,p.secondaryPosition FROM Player p
                JOIN RosterSpot r ON r.playerId=p.id JOIN Team t ON t.id=r.teamId
                WHERE p.secondaryPosition<>p.position LIMIT 1|})
      in
      let* page =
        get
          ("/players?team="
          ^ Value.text secondary "abbreviation"
          ^ "&position="
          ^ Value.text secondary "secondaryPosition")
      in
      Expect.check
        (List.exists
           (fun player ->
             Yojson.Safe.equal (player |. "slug")
               (`String (Value.text secondary "slug")))
           (list (page |. "players")))
        "Expected a secondary-position match";
      let* alias = get "/players?q=cam-christie" in
      Expect.string "cameron-christie"
        (alias |. "players" |> at 0 |. "slug" |> str);
      Lwt.return_unit);

  rehearsal
    "Rank only qualifying regular season appearances and weight shooting by \
     attempts" (fun { get; database; _ } ->
      let players =
        database (fun db ->
            let roster =
              Database.query db
                "SELECT playerId,teamId FROM RosterSpot WHERE teamId=(SELECT \
                 id FROM Team WHERE abbreviation='BOS') ORDER BY playerId \
                 LIMIT 4"
            in
            let home = Value.int (List.hd roster) "teamId" in
            let away =
              Value.int
                (Database.one db "SELECT id FROM Team WHERE abbreviation='LAL'")
                "id"
            in
            for i = 1 to 35 do
              let game =
                Value.int
                  (Database.one db
                     ~params:
                       [
                         Value.Text
                           (if i = 35 then "PLAY_IN" else "REGULAR_SEASON");
                         Value.Int i;
                         Value.Int home;
                         Value.Int away;
                         (if i = 35 then Value.Text "E-7-8" else Value.Null);
                         (if i = 34 then Value.Null else Value.Int 1);
                       ]
                     {|INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,status,seed,homeScore,awayScore,playInSlot,revealedAt)
                       SELECT currentSeasonId,?,?,?,?,'FINAL',1,99,98,?,? FROM LeagueSettings RETURNING id|})
                  "id"
              in
              if not (i > 2 && i < 34) then
                List.iteri
                  (fun index row ->
                    let dnp = index = 3 && i = 2 in
                    let makes = if dnp || index = 2 then 0 else 1 in
                    let attempts = if makes = 1 && i = 2 then 4 else makes in
                    Seed.Sql.run db
                      ~params:
                        [
                          Value.Int game;
                          Value.field row "playerId";
                          Value.Int home;
                          Value.Int (if dnp then 0 else 10);
                          (if dnp then Value.Text "Rest" else Value.Null);
                          Value.Int (4 * makes);
                          Value.Int makes;
                          Value.Int attempts;
                          Value.Int makes;
                          Value.Int attempts;
                          Value.Int makes;
                          Value.Int attempts;
                        ]
                      "INSERT INTO BoxScoreLine VALUES \
                       (?,?,?,0,?,?,?,0,0,0,0,0,0,0,0,?,?,?,?,?,?,0)")
                  roster
            done;
            List.map (fun row -> Value.int row "playerId") roster)
      in
      let id index = List.nth players index in
      let* () =
        Lwt_list.iter_s
          (fun stat ->
            let* result = get ("/leaders?stat=" ^ stat) in
            Expect.int ~what:"minimum games" 2 (result |. "minGames" |> int);
            let leaders = result |. "leaders" in
            Expect.check
              (List.map
                 (fun leader ->
                   ( leader |. "rank" |> int,
                     leader |. "player" |. "id" |> int,
                     leader |. "value" |> num,
                     leader |. "games" |> int ))
                 (list leaders)
              = [ (1, id 0, 0.4, 2); (2, id 1, 0.4, 2) ])
              "Unexpected %s leaders %s" stat
              (Yojson.Safe.to_string leaders);
            let* limited = get ("/leaders?limit=1&stat=" ^ stat) in
            same (`List [ at 0 leaders ]) (limited |. "leaders");
            Lwt.return_unit)
          [ "FG_PCT"; "THREE_PCT"; "FT_PCT" ]
      in
      let* points = get "/leaders" in
      Expect.check
        (List.map
           (fun leader -> leader |. "player" |. "id" |> int)
           (list (points |. "leaders"))
        = List.filteri (fun index _ -> index < 3) players)
        "Unexpected default leaders";
      Lwt.return_unit);

  rehearsal
    "Validate complete trades and refuse stale approvals and replaced contracts"
    (fun { get; write; database; fixture; _ } ->
      database (fun db ->
          Database.exec db
            "UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026");
      let participant team =
        obj [ ("team", `String team); ("signed", `Bool true) ]
      in
      let participants = [ participant "BOS"; participant "LAL" ] in
      let asset slug from_team to_team =
        obj
          [
            ("playerSlug", `String slug);
            ("fromTeam", `String from_team);
            ("toTeam", `String to_team);
          ]
      in
      let outgoing = asset "api-fixture-bos-1" "BOS" "LAL" in
      let incoming = asset "api-fixture-lal-1" "LAL" "BOS" in
      let tradable = (Option.get fixture).tradable_pick in
      let pick =
        obj
          [
            ("fromTeam", `String "BOS");
            ("toTeam", `String "LAL");
            ("pickId", `Int tradable);
          ]
      in
      let swap =
        obj
          [
            ("participants", `List participants);
            ("assets", `List [ outgoing; incoming ]);
            ("notes", `String "private paper agreement");
            ("actorNote", `String "private actor");
          ]
      in
      let team = participant "SEA" in
      let field key value = obj [ (key, value) ] in
      let* () =
        Lwt_list.iter_s
          (fun (patch, expected) ->
            Lwt_list.iter_s
              (fun action ->
                let* result =
                  write ~status:400 ("/trades/" ^ action)
                    ~body:(merge swap patch)
                in
                Expect.string
                  ~what:("field for " ^ Yojson.Safe.to_string patch)
                  expected
                  (result |. "error" |. "details" |. "field" |> str);
                Lwt.return_unit)
              [ "validate"; "approve" ])
          [
            (field "participants" (`List [ team ]), "participants");
            ( field "participants" (`List (participants @ [ team; team ])),
              "participants" );
            ( field "participants"
                (`List (participants @ [ List.hd participants ])),
              "participants" );
            ( field "participants" (`List (participants @ [ team ])),
              "participants[2].team" );
            ( obj
                [
                  ( "participants",
                    `List
                      (participants
                      @ [ merge team (field "team" (`String "XXX")) ]) );
                  ( "assets",
                    `List
                      [
                        outgoing;
                        merge incoming (field "toTeam" (`String "XXX"));
                      ] );
                ],
              "participants[2].team" );
            (field "assets" (`List []), "assets");
            (field "assets" (`List (List.init 65 (fun _ -> pick))), "assets");
            (field "assets" (`List [ outgoing; outgoing ]), "assets");
            (field "assets" (`List [ pick; pick ]), "assets");
            ( field "assets"
                (`List [ outgoing; merge incoming (field "pickId" (`Int 1)) ]),
              "assets[1]" );
            ( field "assets"
                (`List [ outgoing; merge pick (field "toTeam" (`String "SEA")) ]),
              "assets[1].toTeam" );
            ( field "assets"
                (`List [ outgoing; merge pick (field "pickId" (`Int 999999)) ]),
              "assets[1].pickId" );
            ( field "assets"
                (`List
                   [
                     outgoing;
                     merge incoming
                       (field "playerSlug" (`String "no-such-player"));
                   ]),
              "assets[1].playerSlug" );
            (field "actorNote" (`Int 42), "actorNote");
            (field "actorNote" (`String (String.make 301 'a')), "actorNote");
          ]
      in
      let* () =
        Lwt_list.iter_s
          (fun reason ->
            Lwt.map ignore
              (write ~status:400 "/trades/approve"
                 ~body:
                   (obj
                      [
                        ("participants", `List participants);
                        ("assets", `List [ outgoing ]);
                        ("overrideReason", `String reason);
                      ])))
          [ "\u{a0}"; "\u{2003}"; "\u{3000}" ]
      in
      let unsigned =
        [
          List.hd participants;
          obj [ ("team", `String "LAL"); ("signed", `Bool false) ];
        ]
      in
      let* mixed =
        write ~status:409 "/trades/approve"
          ~body:
            (obj
               [
                 ("participants", `List unsigned);
                 ("assets", `List [ outgoing ]);
                 ("overrideReason", `String "Cap");
               ])
      in
      Expect.matching ~what:"error message" (Expect.regexp "signed")
        (mixed |. "error" |. "message" |> str);
      let* trades = get "/admin/trades" in
      same (`List []) (trades |. "trades");
      let* audit = get "/admin/audit" in
      same (`List []) (audit |. "entries");
      let* pending = write ~status:201 "/trades" ~body:swap in
      let* pending_pick =
        write ~status:201 "/trades"
          ~body:
            (obj
               [
                 ("participants", `List participants); ("assets", `List [ pick ]);
               ])
      in
      let* approved =
        write ~status:201 "/trades/approve"
          ~body:
            (merge swap (field "assets" (`List [ outgoing; incoming; pick ])))
      in
      let* stale =
        write "/trades/validate"
          ~body:
            (merge swap
               (field "assets"
                  (`List
                     [
                       outgoing;
                       merge incoming
                         (field "playerSlug" (`String "api-fixture-lal-2"));
                     ])))
      in
      same (`List []) (stale |. "teams");
      Expect.strings [ "ASSET_UNAVAILABLE" ]
        (List.map
           (fun issue -> issue |. "code" |> str)
           (list (stale |. "issues")));
      let* () =
        Lwt_list.iter_s
          (fun trade ->
            let id = scalar (trade |. "data" |. "id") in
            let* failed =
              write ~status:409
                ("/trades/" ^ id ^ "/approve")
                ~body:(obj [ ("overrideReason", `String "No") ])
            in
            Expect.string "ASSET_UNAVAILABLE"
              (failed |. "error" |. "details" |. "issues" |> at 0 |. "code"
             |> str);
            let* trade = get ("/admin/trades/" ^ id) in
            Expect.string "PENDING" (trade |. "status" |> str);
            Lwt.return_unit)
          [ pending; pending_pick ]
      in
      let check_feed () =
        let* feed = get "/transactions?team=BOS&limit=10" in
        let items = feed |. "transactions" in
        let* team = get "/teams/BOS" in
        same items (team |. "transactions");
        List.iter
          (fun item ->
            Expect.strings
              [
                "createdAt";
                "id";
                "kind";
                "playerSlug";
                "seasonYear";
                "simDay";
                "summary";
                "teams";
              ]
              (List.sort String.compare (J.keys item)))
          (list items);
        Lwt.return items
      in
      let* public_items = check_feed () in
      same
        (`List [ approved |. "auditId" ])
        (`List (List.map (fun item -> item |. "id") (list public_items)));
      let summary = public_items |> at 0 |. "summary" |> str in
      Expect.matching ~what:"summary"
        (Expect.regexp "Fixture BOS player 1 from BOS to LAL")
        summary;
      Expect.matching ~what:"summary"
        (Expect.regexp "BOS 2027 round 1 pick from BOS to LAL")
        summary;
      Expect.string "BOS"
        (pending_pick |. "data" |. "assets" |> at 0 |. "originalTeam" |> str);
      Expect.not_matching ~what:"public feed" (Expect.regexp "private")
        (Yojson.Safe.to_string public_items);
      let* team_audit = get "/admin/audit?team=BOS" in
      Expect.int ~what:"BOS audit entries" 3 (length (team_audit |. "entries"));
      let* release =
        write "/players/api-fixture-bos-1/release"
          ~body:
            (obj
               [
                 ("fromTeam", `String "LAL");
                 ("reason", `String "Contract expired");
               ])
      in
      let listing = "/free-agents/" ^ scalar (release |. "data" |. "id") in
      let* bid =
        write ~status:201 (listing ^ "/bids")
          ~body:
            (obj
               [
                 ("expectedBidRound", `Int 1);
                 ("team", `String "LAL");
                 ("salaryCost", `Int 4);
               ])
      in
      let* signing =
        write (listing ^ "/award")
          ~body:(obj [ ("bidId", bid |. "data" |. "id") ])
      in
      let* failed =
        write ~status:409
          ("/trades/" ^ scalar (approved |. "data" |. "id") ^ "/revert")
          ~body:(obj [ ("reason", `String "Correct") ])
      in
      Expect.string "TRADE_DEPENDENCY" (failed |. "error" |. "code" |> str);
      same (release |. "auditId") (failed |. "error" |. "details" |. "auditId");
      let* current = get "/players/api-fixture-bos-1" in
      Expect.string "LAL" (current |. "player" |. "team" |> str);
      Expect.int ~what:"salary" 4 (current |. "player" |. "salaryCost" |> int);
      let* _ = write ("/audit/" ^ scalar (signing |. "auditId") ^ "/undo") in
      Lwt.map ignore (check_feed ()));

  rehearsal
    "Reversal keeps its deadline exception but rechecks lineups and season"
    (fun { get; write; database; _ } ->
      database (fun db ->
          Database.exec db
            "UPDATE SimSeason SET phase='REGULAR_SEASON' WHERE startYear=2026");
      let participant team =
        obj [ ("team", `String team); ("signed", `Bool true) ]
      in
      let asset slug from_team to_team =
        obj
          [
            ("playerSlug", `String slug);
            ("fromTeam", `String from_team);
            ("toTeam", `String to_team);
          ]
      in
      let swap =
        obj
          [
            ("participants", `List [ participant "BOS"; participant "LAL" ]);
            ( "assets",
              `List
                [
                  asset "api-fixture-bos-1" "BOS" "LAL";
                  asset "api-fixture-lal-1" "LAL" "BOS";
                ] );
          ]
      in
      let* trade = write ~status:201 "/trades/approve" ~body:swap in
      let revert status =
        write ~status
          ("/trades/" ^ scalar (trade |. "data" |. "id") ^ "/revert")
          ~body:(obj [ ("reason", `String "Correct the swap") ])
      in
      database (fun db ->
          Database.exec db
            {|UPDATE SimSeason SET phase='PLAY_IN',tradeDeadlinePassed=1 WHERE startYear=2026;
              INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
                SELECT p.id,l.currentSeasonId,'Temporary',1,1 FROM Player p,LeagueSettings l
                WHERE p.slug LIKE 'api-fixture-bos-%' AND p.slug NOT IN ('api-fixture-bos-2','api-fixture-bos-3','api-fixture-bos-4','api-fixture-bos-5');|});
      let* failed = revert 409 in
      Expect.string "LINEUP_UNAVAILABLE"
        (failed |. "error" |. "details" |. "issues" |> at 0 |. "code" |> str);
      database (fun db ->
          Database.exec db
            "DELETE FROM Injury; UPDATE LeagueSettings SET \
             currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2027)");
      let* _ = revert 409 in
      database (fun db ->
          Database.exec db
            "UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM \
             SimSeason WHERE startYear=2026)");
      let* _ = revert 200 in
      let* feed = get "/transactions" in
      Expect.matching ~what:"summary"
        (Expect.regexp "Reversed.*Fixture BOS player 1 from LAL to BOS")
        (feed |. "transactions" |> at 0 |. "summary" |> str);
      let* player = get "/players/api-fixture-bos-1" in
      Expect.string "BOS" (player |. "player" |. "team" |> str);
      Lwt.return_unit);

  rehearsal "Prune only expired references and undo partial restores atomically"
    (fun { get; write; database; snapshots; _ } ->
      let* _ =
        write ~status:400 "/snapshots"
          ~body:
            (obj [ ("reason", `String "Invalid"); ("actorNote", `String " ") ])
      in
      Expect.check
        (not (Sys.file_exists snapshots))
        "Expected no snapshot directory";
      let* _ =
        write ~status:201 "/snapshots"
          ~body:(obj [ ("reason", `String "Before edit") ])
      in
      let unrelated = snapshots / (String.make 32 'a' ^ ".db") in
      Out_channel.with_open_bin unrelated (fun channel ->
          Out_channel.output_string channel "other database");
      Unix.utimes unrelated 1. 1.;
      let* change =
        write ~meth:`PATCH "/settings"
          ~body:
            (obj
               [
                 ("expectedSeasonYear", `Int 2026);
                 ("salaryCap", `Int 47);
                 ("confirmation", `String "CAPS");
                 ("reason", `String "Trial");
               ])
      in
      Expect.check
        (Sys.file_exists unrelated)
        "Expected the unrelated file to survive pruning";
      let listing () =
        List.sort String.compare (Array.to_list (Sys.readdir snapshots))
      in
      let files = listing () in
      let* audit = get "/admin/audit" in
      database (fun db ->
          Database.exec db
            {|CREATE TRIGGER fail_rollback BEFORE INSERT ON LeagueTransaction
              WHEN NEW.kind='ROLLBACK' BEGIN SELECT RAISE(ABORT,'fixture rollback error'); END|});
      let path = "/audit/" ^ scalar (change |. "auditId") ^ "/undo" in
      let* _ = write ~status:500 path in
      let* audit_after = get "/admin/audit" in
      same audit audit_after;
      let* settings = get "/admin/settings" in
      Expect.int ~what:"salary cap" 47 (settings |. "salaryCap" |> int);
      Expect.strings files (listing ());
      database (fun db -> Database.exec db "DROP TRIGGER fail_rollback");
      let* _ = write path in
      let* settings = get "/admin/settings" in
      Expect.int ~what:"salary cap" 45 (settings |. "salaryCap" |> int);
      Lwt.return_unit);

  rehearsal "Reject swapped checkpoints with and without stored digests"
    (fun { request; write; database; snapshots; get; _ } ->
      let* first =
        write ~status:201 "/snapshots"
          ~body:(obj [ ("reason", `String "Before change") ])
      in
      let* _ =
        write "/popularity"
          ~body:(obj [ ("value", `Int 71); ("reason", `String "After first") ])
      in
      let* last =
        write ~status:201 "/snapshots"
          ~body:(obj [ ("reason", `String "After change") ])
      in
      let point id =
        database (fun db ->
            Database.one db
              ~params:[ Value.Int (int id) ]
              "SELECT snapshotFile,snapshotDigest FROM LeagueTransaction WHERE \
               id=?")
      in
      let saved = point (first |. "auditId") in
      Expect.matching ~what:"digest"
        (Expect.regexp "^[a-f0-9]{64}$")
        (Value.text saved "snapshotDigest");
      let contents =
        In_channel.with_open_bin
          (snapshots / Value.text (point (last |. "auditId")) "snapshotFile")
          In_channel.input_all
      in
      Out_channel.with_open_bin
        (snapshots / Value.text saved "snapshotFile")
        (fun channel -> Out_channel.output_string channel contents);
      let path = "/snapshots/" ^ scalar (first |. "auditId") in
      Lwt_list.iter_s
        (fun legacy ->
          if legacy then
            database (fun db ->
                Database.exec db
                  "UPDATE LeagueTransaction SET snapshotDigest=NULL");
          let* preview = request ~status:409 ("/admin" ^ path) in
          Expect.string "SNAPSHOT_INVALID"
            (preview.value |. "error" |. "code" |> str);
          let* failed =
            write ~status:409 (path ^ "/rollback")
              ~body:
                (obj
                   [
                     ("revision", last |. "auditId");
                     ("confirmation", `String "ROLLBACK");
                     ("reason", `String "Restore");
                   ])
          in
          Expect.string "SNAPSHOT_INVALID" (failed |. "error" |. "code" |> str);
          let* status = get "/status" in
          Expect.int ~what:"popularity" 71 (status |. "popularity" |> int);
          Lwt.return_unit)
        [ false; true ]);

  rehearsal "Reject a stale rollback and explain discarded edits in its audit"
    (fun { get; write; _ } ->
      let* snap =
        write ~status:201 "/snapshots"
          ~body:(obj [ ("reason", `String "Before edit") ])
      in
      let path = "/snapshots/" ^ scalar (snap |. "auditId") in
      let* preview = get ("/admin" ^ path) in
      let* edit =
        write "/popularity"
          ~body:
            (obj [ ("value", `Int 75); ("reason", `String "Another operator") ])
      in
      let body =
        [ ("confirmation", `String "ROLLBACK"); ("reason", `String "Restore") ]
      in
      let* _ = write ~status:400 (path ^ "/rollback") ~body:(obj body) in
      let* failed =
        write ~status:409 (path ^ "/rollback")
          ~body:(obj (body @ [ ("revision", preview |. "revision") ]))
      in
      Expect.string "ROLLBACK_IMPACT_CHANGED"
        (failed |. "error" |. "code" |> str);
      let* status = get "/status" in
      Expect.int ~what:"popularity" 75 (status |. "popularity" |> int);
      let* latest = get ("/admin" ^ path) in
      same (edit |. "auditId") (latest |. "revision");
      let* _ =
        write (path ^ "/rollback")
          ~body:(obj (body @ [ ("revision", latest |. "revision") ]))
      in
      let* audit = get "/admin/audit" in
      let entry = audit |. "entries" |> at 0 in
      let action = entry |. "before" |. "actions" |> at 0 in
      same (edit |. "auditId") (action |. "id");
      Expect.string "Another operator" (action |. "summary" |> str);
      Expect.int ~what:"restored popularity" 50
        (entry |. "after" |. "popularity" |> int);
      Lwt.return_unit);

  rehearsal ~synthetic:false
    "Team pages separate ownerless future rights from tradable holdings"
    (fun { database; get; _ } ->
      let rights =
        database (fun db ->
            Database.query db
              {|SELECT d.id,t.abbreviation AS team,d.protectionNotes FROM DraftPick d JOIN Team t ON t.id=d.originalTeamId
                WHERE d.ownerTeamId IS NULL AND d.status='UNRESOLVED' AND d.draftYear>2028|})
      in
      Expect.check (rights <> []) "Expected ownerless future rights";
      Lwt_list.iter_s
        (fun right ->
          let id = Value.int right "id" and team = Value.text right "team" in
          let* page = get ("/teams/" ^ team) in
          Expect.check
            (not
               (List.exists
                  (fun pick -> Yojson.Safe.equal (pick |. "id") (`Int id))
                  (list (page |. "picks"))))
            "Pick %d should not be a holding" id;
          let pick =
            match
              List.find_opt
                (fun pick -> Yojson.Safe.equal (pick |. "id") (`Int id))
                (list (page |. "unassignedPicks"))
            with
            | Some pick -> pick
            | None -> Expect.fail "Pick %d missing from unassigned picks" id
          in
          Expect.string team (pick |. "originalTeam" |> str);
          same `Null (pick |. "ownerTeam");
          same
            (match Value.field right "protectionNotes" with
            | Value.Text notes -> `String notes
            | _ -> `Null)
            (pick |. "protectionNotes");
          Lwt.return_unit)
        rights)

let () =
  Random.self_init ();
  let started = Unix.gettimeofday () in
  let results =
    Lwt_main.run
      (Lwt_list.map_s
         (fun (name, run) ->
           let begun = Unix.gettimeofday () in
           Lwt.catch
             (fun () ->
               let* () = run () in
               Printf.printf "✔ %s (%.0fms)\n%!" name
                 ((Unix.gettimeofday () -. begun) *. 1000.);
               Lwt.return true)
             (fun error ->
               let message =
                 match error with
                 | Expect.Failed message -> message
                 | J.Type_error (message, json) ->
                     message ^ ": " ^ Yojson.Safe.to_string json
                 | error -> Printexc.to_string error
               in
               Printf.printf "✖ %s\n  %s\n%!" name message;
               Lwt.return false))
         !tests)
  in
  let passed = List.length (List.filter Fun.id results) in
  let failed = List.length results - passed in
  Printf.printf "ℹ tests %d\nℹ pass %d\nℹ fail %d\nℹ duration_ms %.0f\n"
    (List.length results) passed failed
    ((Unix.gettimeofday () -. started) *. 1000.);
  if failed > 0 then exit 1
