open Lwt.Syntax
open Harness
open Api_json

let team_edits api =
  let get = Api_http.get api and admin = Api_http.admin api in
  let write = Api_http.write api in
  Api_http.database api (fun db ->
      Database.exec db "UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2026");
  let team () = get "/teams/BOS" in
  let audit () =
    let* audit = admin "/audit" in
    Lwt.return (List.nth_opt (list (audit $ "entries")) 0)
  in
  let audit_entry () =
    let* entry = audit () in
    match entry with
    | Some entry -> Lwt.return entry
    | None -> Expect.fail "Expected an audit entry"
  in
  let* initial = team () in
  let roster = initial $ "roster" in
  let rotation =
    map
      (fun row ->
        o
          [
            ("playerSlug", row $ "slug");
            ("rotationOrder", row $ "rotationOrder");
            ("isStarter", row $ "isStarter");
            ("targetMinutes", row $ "targetMinutes");
          ])
      roster
  in
  let expected =
    l
      (map
         (fun row ->
           o
             [
               ("slug", row $ "slug");
               ("rotationOrder", row $ "rotationOrder");
               ("isStarter", row $ "isStarter");
               ("targetMinutes", row $ "targetMinutes");
             ])
         roster)
  in
  let rotate ?(extra = []) players code =
    write ~code ~meth:`PUT "/teams/BOS/rotation"
      (o (("players", l players) :: extra))
  in
  let change players index patch =
    replace index (set patch (List.nth players index)) players
  in
  let full =
    List.mapi
      (fun index row ->
        set [ ("targetMinutes", if index < 5 then i 48 else null) ] row)
      rotation
  in
  let* () =
    Lwt_list.iter_s
      (fun (players, code) -> Lwt.map ignore (rotate players code))
      [
        (List.tl rotation, 409);
        ( change rotation 0
            [ ("playerSlug", List.nth rotation 1 $ "playerSlug") ],
          400 );
        (change rotation 0 [ ("playerSlug", s "api-fixture-lal-1") ], 400);
        (change rotation 0 [ ("rotationOrder", i 2) ], 400);
        (change rotation 0 [ ("rotationOrder", i 16) ], 400);
        (change rotation 0 [ ("targetMinutes", i 49) ], 400);
        (change rotation 5 [ ("isStarter", b true) ], 400);
        (change full 5 [ ("targetMinutes", i 1) ], 400);
        (rotation, 409);
      ]
  in
  let* view = team () in
  same ~what:"roster" roster (view $ "roster");
  let* entry = audit () in
  ok "no audit entries" (entry = None);
  let* save = rotate ~extra:[ ("expected", expected) ] full 200 in
  let* _ = rotate full 409 in
  let* _ = rotate ~extra:[ ("expected", expected) ] rotation 409 in
  let* entry = audit_entry () in
  same ~what:"audit id" (save $ "auditId") (entry $ "id");
  let* _ =
    write (Printf.sprintf "/audit/%d/undo" (int (save $ "auditId"))) empty
  in
  let* view = team () in
  same ~what:"roster" roster (view $ "roster");

  let tactics =
    set [ ("pace", i 2); ("notes", s "Opening week") ] (initial $ "tactics")
  in
  let set_tactics body code =
    write ~code ~meth:`PUT "/teams/BOS/tactics" body
  in
  let* () =
    Lwt_list.iter_s
      (fun (key, value) ->
        let* denied = set_tactics (set [ (key, value) ] tactics) 400 in
        str_is ~what:"field" key (denied $ "error" $ "details" $ "field");
        Lwt.return_unit)
      [
        ("pace", i (-3));
        ("threePointEmphasis", i 3);
        ("loadManagement", i (-1));
        ("defensiveFocus", s "ZONE");
        ("developmentPlan", s "NONE");
      ]
  in
  let* saved =
    set_tactics (set [ ("expected", initial $ "tactics") ] tactics) 200
  in
  let* _ = set_tactics tactics 409 in
  let* _ =
    set_tactics
      (set [ ("pace", i 1); ("expected", initial $ "tactics") ] tactics)
      409
  in
  let* entry = audit_entry () in
  same ~what:"audit id" (saved $ "auditId") (entry $ "id");
  let* cleared = set_tactics (set [ ("notes", null) ] tactics) 200 in
  same ~what:"notes" null (cleared $ "data" $ "notes");
  let assign role body code =
    write ~code ~meth:`PUT ("/teams/BOS/staff/" ^ role) body
  in
  let* denied = assign "OTHER" (o [ ("quality", i 3) ]) 400 in
  str_is ~what:"field" "role" (denied $ "error" $ "details" $ "field");
  let* denied = assign "NUTRITION" (o [ ("quality", i 11) ]) 400 in
  str_is ~what:"field" "quality" (denied $ "error" $ "details" $ "field");
  let staff_role role view =
    find ~what:"staff role" (by "role" (s role)) (view $ "staff")
  in
  let* () =
    Lwt_list.iter_s
      (fun role ->
        let expected = staff_role role initial in
        let member =
          o
            [
              ("name", s "Rehearsal staff");
              ("quality", i 8);
              ("plan", s "Public plan");
              ("actorNote", s "Private reason");
            ]
        in
        let* updated =
          assign role (set [ ("expected", expected) ] member) 200
        in
        let* _ = assign role member 409 in
        let* _ =
          assign role
            (set [ ("quality", i 6); ("expected", expected) ] member)
            409
        in
        let* entry = audit_entry () in
        same ~what:"audit id" (updated $ "auditId") (entry $ "id");
        let* entry = audit_entry () in
        ok "summary names the role"
          (contains (str (entry $ "summary")) (String.lowercase_ascii role));
        let* entry = audit_entry () in
        same ~what:"actorNote" (member $ "actorNote") (entry $ "actorNote");
        let* view = team () in
        same ~what:"staff" (updated $ "data") (staff_role role view);
        ok "the public team hides the actor note"
          (not
             (contains
                (Yojson.Safe.to_string view)
                (str (member $ "actorNote"))));
        let* clear =
          assign role
            (o [ ("name", null); ("plan", null); ("quality", i 8) ])
            200
        in
        same ~what:"cleared staff"
          (o
             [
               ("role", s role); ("name", null); ("plan", null); ("quality", i 8);
             ])
          (clear $ "data");
        Lwt.return_unit)
      [ "NUTRITION"; "DEVELOPMENT" ]
  in
  let* view = team () in
  same ~what:"head coach"
    (staff_role "HEAD_COACH" initial)
    (staff_role "HEAD_COACH" view);

  let settings patch code =
    write ~code ~meth:`PATCH "/settings"
      (set patch
         (o
            [
              ("expectedSeasonYear", i 2026);
              ("confirmation", s "CAPS");
              ("reason", s "Vote");
            ]))
  in
  let* _ = settings [ ("salaryCap", i 11) ] 400 in
  let* _ = settings [ ("salaryCap", i 15) ] 200 in
  let* _ = settings [ ("rosterMin", i 16); ("rosterMax", i 16) ] 400 in
  let first = first roster in
  let contract salary_cost code =
    write ~code ~meth:`PATCH
      (Printf.sprintf "/players/%s/contract" (slug first))
      (o
         [
           ("salaryCost", i salary_cost);
           ("fromTeam", s "BOS");
           ("reason", s "Reprice");
         ])
  in
  let* before = audit_entry () in
  let* denied = contract 2 409 in
  str_is ~what:"error code" "CAP_EXCEEDED" (denied $ "error" $ "code");
  let* view = team () in
  int_is ~what:"cap used" 15 (view $ "cap" $ "used");
  let* entry = audit_entry () in
  same ~what:"audit id" (before $ "id") (entry $ "id");
  let* restored = settings [ ("salaryCap", i 45) ] 200 in
  let* _ = contract 5 409 in
  let* entry = audit_entry () in
  same ~what:"audit id" (restored $ "auditId") (entry $ "id");
  let* view = team () in
  int_is ~what:"cap used" 15 (view $ "cap" $ "used");
  let* _ = contract 4 200 in
  let* entry = audit_entry () in
  ok "summary names the player"
    (contains (str (entry $ "summary")) (str (first $ "name")));
  let* _ = settings [ ("maxIndividualSalary", i 2) ] 200 in
  let* repriced = contract 3 200 in
  int_is ~what:"salary cost" 3 (repriced $ "data" $ "salaryCost");
  Lwt.return_unit

let oversized_roster api =
  Api_http.database api (fun db ->
      Database.exec db
        {|UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2026;
          UPDATE RosterSpot SET teamId=(SELECT id FROM Team WHERE abbreviation='SEA'),rotationOrder=NULL,isStarter=0,targetMinutes=NULL
            WHERE playerId IN (SELECT playerId FROM RosterSpot ORDER BY playerId LIMIT 101)|});
  let* team = Api_http.get api "/teams/SEA" in
  let players =
    List.mapi
      (fun index row ->
        o
          [
            ("playerSlug", row $ "slug");
            ("isStarter", b (index = 0));
            ("rotationOrder", if index = 0 then i 1 else null);
            ("targetMinutes", null);
          ])
      (list (team $ "roster"))
  in
  let* result =
    Api_http.write api ~meth:`PUT "/teams/SEA/rotation"
      (o [ ("players", l players) ])
  in
  Expect.int ~what:"rotation size" 101 (length (result $ "data"));
  same ~what:"first starter" (b true) (first (result $ "data") $ "isStarter");
  Lwt.return_unit
