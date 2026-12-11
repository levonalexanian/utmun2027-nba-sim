INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'UTA', 'UTA', 2, 'AVAILABLE', NULL),
    (2026, 2, 'UTA', 'SAS', 35, 'AVAILABLE', NULL),
    (2027, 1, 'UTA', NULL, NULL, 'UNRESOLVED',
        'Rank the 2027 UTA, CLE and MIN firsts. MEM receives the earliest, UTA the middle and PHX the latest. UTA cannot draw No. 1–5.'),
    (2027, 2, 'UTA', 'IND', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'UTA', 'UTA', NULL, 'UNRESOLVED',
        'UTA gets the earlier 2028 UTA/CLE first. Compare the later one with the 2028 ATL first: ATL gets the earlier of those two and CLE the later.'),
    (2028, 2, 'UTA', 'OKC', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'UTA', NULL, NULL, 'UNRESOLVED',
        'If the 2029 MIN first is No. 6–30, UTA gets the earliest two of the UTA/CLE/MIN firsts and CHA the latest. If MIN draws No. 1–5, MIN keeps it, its 2029 second goes to UTA, and UTA gets the earlier UTA/CLE first and CHA the later.'),
    (2029, 2, 'UTA', 'UTA', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'UTA', 'UTA', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'UTA', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2030 UTA and LAC seconds. UTA gets the later pick.'),
    (2031, 1, 'UTA', 'UTA', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'UTA', 'UTA', NULL, 'AVAILABLE', NULL);
