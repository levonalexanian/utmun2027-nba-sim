INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'MIN', 'DET', 21, 'AVAILABLE', NULL),
    (2026, 2, 'MIN', 'WAS', 51, 'AVAILABLE', NULL),
    (2027, 1, 'MIN', NULL, NULL, 'UNRESOLVED',
        'See 2027 UTA round 1 for the linked terms.'),
    (2027, 2, 'MIN', 'POR', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'MIN', 'MIN', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'MIN', 'SAS', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'MIN', NULL, NULL, 'UNRESOLVED',
        'If the 2029 MIN first is legacy No. 6–30, UTA gets the earliest two of the UTA/CLE/MIN firsts and CHA the latest. If the MIN first is at legacy No. 1–5, MIN keeps it, its 2029 second goes to UTA, and UTA gets the earlier UTA/CLE first and CHA the later.'),
    (2029, 2, 'MIN', 'MIN', NULL, 'UNRESOLVED',
        'MIN keeps its second if UTA receives the MIN first. UTA gets the second if MIN keeps its first at legacy No. 1–5. If CHA receives the MIN first, the guide literally sends the second to UTA. The dais must decide whether entering the pool instead counts as conveyance to UTA, leaving the second with MIN.'),
    (2030, 1, 'MIN', 'MIN', NULL, 'UNRESOLVED',
        'See 2030 DAL round 1 for the linked terms.'),
    (2030, 2, 'MIN', 'DET', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'MIN', 'SAC', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'MIN', NULL, NULL, 'UNRESOLVED',
        'CHI gets the earlier of the 2031 GSW and MIN seconds. DET gets the later pick.');
