module Value = Seed.Value

let fixture_players =
  [ "api-fixture-agent-a"; "api-fixture-agent-b"; "api-fixture-agent-c" ]

type t = { tradable_pick : int }

let copy source target =
  Database.with_db ~read_only:true source (fun db ->
      Seed.Sql.run db ~params:[ Value.Text target ] "VACUUM INTO ?")

let returning_id db ?params sql = Value.int (Database.one db ?params sql) "id"

let populate db =
  Database.exec db
    {|BEGIN;
      DELETE FROM FreeAgentAllowedTeam;
      DELETE FROM FreeAgent;
      DELETE FROM DraftPick;
      DELETE FROM DraftProspect;
      DELETE FROM HistoricalSeasonStat;
      DELETE FROM OpeningRosterSpot;
      DELETE FROM RosterSpot;
      DELETE FROM PlayerContract;
      DELETE FROM PlayerRating;
      DELETE FROM Player;|};
  let season =
    Value.int
      (Database.one db
         "SELECT currentSeasonId AS id FROM LeagueSettings WHERE id=1")
      "id"
  in
  let teams =
    Database.query db
      "SELECT id, abbreviation, isExpansion FROM Team ORDER BY abbreviation"
  in
  Expect.int ~what:"teams" 32 (List.length teams);
  let add_player ?name ?(salary = 1) slug =
    let name = Option.value name ~default:slug in
    let id =
      returning_id db
        ~params:[ Value.Text slug; Value.Text name; Value.Int salary ]
        "INSERT INTO Player(slug,name,position,openingSalaryCost) VALUES \
         (?,?,'SF',?) RETURNING id"
    in
    Seed.Sql.run db ~params:[ Value.Int id ]
      {|INSERT INTO PlayerRating(playerId,basis,offense,defense,shooting,playmaking,rebounding,durability,overall)
        VALUES (?,'PROJECTION',62,60,58,55,55,80,60)|};
    id
  in
  let listing player =
    returning_id db
      ~params:[ Value.Int season; Value.Int player ]
      "INSERT INTO FreeAgent(seasonId,playerId,status) VALUES \
       (?,?,'AVAILABLE') RETURNING id"
  in
  List.iter
    (fun team ->
      if not (Value.truthy (Value.field team "isExpansion")) then
        let abbreviation = Value.text team "abbreviation" in
        for slot = 1 to 15 do
          let slug =
            Printf.sprintf "api-fixture-%s-%d"
              (String.lowercase_ascii abbreviation)
              slot
          in
          let player =
            add_player
              ~name:(Printf.sprintf "Fixture %s player %d" abbreviation slot)
              slug
          in
          Seed.Sql.run db
            ~params:
              [
                Value.field team "id";
                Value.Int player;
                Value.Int slot;
                Value.Int (if slot <= 5 then 1 else 0);
                (if slot <= 5 then Value.Int 30 else Value.Null);
              ]
            "INSERT INTO \
             RosterSpot(teamId,playerId,rotationOrder,isStarter,targetMinutes) \
             VALUES (?,?,?,?,?)";
          Seed.Sql.run db
            ~params:[ Value.Int player; Value.Int 1 ]
            "INSERT INTO \
             PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES \
             (?,'ACTIVE',?,2026)"
        done)
    teams;
  (match fixture_players with
  | [ a; b; c ] ->
      ignore (listing (add_player a));
      let restricted = listing (add_player b) in
      Seed.Sql.run db
        ~params:[ Value.Int restricted; Value.Text "SEA" ]
        "INSERT INTO FreeAgentAllowedTeam(freeAgentId,teamId) SELECT ?,id FROM \
         Team WHERE abbreviation=?";
      ignore (add_player c)
  | _ -> assert false);
  ignore (add_player ~name:"José Núñez" "jose-nunez");
  ignore (add_player ~name:"Đorđe Łukasz" "display-name-fixture");
  List.iter
    (fun year ->
      for rank = 1 to 64 do
        let slug = Printf.sprintf "api-fixture-prospect-%d-%d" year rank in
        let name =
          if year = 2026 && rank = 1 then "Rehearsal Prospect Jr." else slug
        in
        Seed.Sql.run db
          ~params:
            [
              Value.Int (add_player ~name slug); Value.Int year; Value.Int rank;
            ]
          "INSERT INTO DraftProspect(playerId,draftYear,scoutingRank) VALUES \
           (?,?,?)"
      done)
    [ 2026; 2027 ];
  List.iter
    (fun year ->
      List.iter
        (fun round ->
          let published = ref ((round - 1) * 30) in
          List.iter
            (fun team ->
              let number =
                if
                  year = 2026
                  && not (Value.truthy (Value.field team "isExpansion"))
                then begin
                  incr published;
                  Value.Int !published
                end
                else Value.Null
              in
              Seed.Sql.run db
                ~params:
                  [
                    Value.Int year;
                    Value.Int round;
                    Value.field team "id";
                    Value.field team "id";
                    number;
                  ]
                {|INSERT INTO DraftPick(draftYear,round,originalTeamId,ownerTeamId,originalPickNumber,status)
                  VALUES (?,?,?,?,?,'AVAILABLE')|})
            teams)
        [ 1; 2 ])
    [ 2026; 2027; 2028; 2029; 2030; 2031 ];
  Database.exec db
    {|UPDATE DraftPick SET status='UNRESOLVED', protectionNotes='Smoke test protection',
        resolutionNotes='Prior ruling', resolvedAt=1723456789000
      WHERE draftYear=2026 AND originalPickNumber=1;
      COMMIT;|};
  let pick =
    Database.one db
      {|SELECT d.id FROM DraftPick d JOIN Team t ON d.ownerTeamId=t.id
        WHERE draftYear=2027 AND t.abbreviation='BOS' AND round=1|}
  in
  { tradable_pick = Value.int pick "id" }

let prepare ~synthetic source target =
  copy source target;
  if synthetic then Some (Database.with_db target populate) else None
