INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'CLE', 'ATL', 23, 'AVAILABLE', NULL),
    (2026, 2, 'CLE', 'LAC', 52, 'AVAILABLE', NULL),
    (2027, 1, 'CLE', NULL, NULL, 'UNRESOLVED',
        'See 2027 UTA round 1 for the linked terms.'),
    (2027, 2, 'CLE', 'CHI', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'CLE', 'CLE', NULL, 'UNRESOLVED',
        'See 2028 ATL round 1 for the linked terms.'),
    (2028, 2, 'CLE', 'UTA', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'CLE', NULL, NULL, 'UNRESOLVED',
        'If the 2029 MIN first is legacy No. 6–30, UTA gets the earliest two of the UTA/CLE/MIN firsts and CHA the latest. If the MIN first is at legacy No. 1–5, MIN keeps it, its 2029 second goes to UTA, and UTA gets the earlier UTA/CLE first and CHA the later.'),
    (2029, 2, 'CLE', 'ATL', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'CLE', 'CLE', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'CLE', 'SAS', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'CLE', 'CLE', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'CLE', NULL, NULL, 'UNRESOLVED',
        'UTA gets the earlier of the 2031 BOS and CLE seconds. BOS gets the later pick.');
