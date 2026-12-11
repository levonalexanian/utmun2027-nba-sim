INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'MIN', 'DET', 21, 'AVAILABLE', NULL),
    (2026, 2, 'MIN', 'WAS', 51, 'AVAILABLE', NULL),
    (2027, 1, 'MIN', NULL, NULL, 'UNRESOLVED',
        'Rank the 2027 UTA, CLE and MIN firsts. MEM receives the earliest, UTA the middle and PHX the latest. UTA cannot draw No. 1–5.'),
    (2027, 2, 'MIN', 'POR', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'MIN', 'MIN', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'MIN', 'SAS', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'MIN', NULL, NULL, 'UNRESOLVED',
        'If the 2029 MIN first is No. 6–30, UTA gets the earliest two of the UTA/CLE/MIN firsts and CHA the latest. If MIN draws No. 1–5, MIN keeps it, its 2029 second goes to UTA, and UTA gets the earlier UTA/CLE first and CHA the later.'),
    (2029, 2, 'MIN', 'MIN', NULL, 'UNRESOLVED',
        'MIN keeps its second if its No. 6–30 first enters the 2029 UTA/CLE/MIN pool. If the MIN first is protected at No. 1–5, the second goes to UTA.'),
    (2030, 1, 'MIN', 'MIN', NULL, 'UNRESOLVED',
        'DAL gets the later of the 2030 DAL and SAS firsts. SAS may swap the earlier one for the 2030 MIN first at No. 2–30. MIN keeps No. 1, or receives the later of its first and the first remaining with SAS.'),
    (2030, 2, 'MIN', 'DET', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'MIN', 'SAC', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'MIN', NULL, NULL, 'UNRESOLVED',
        'CHI gets the earlier of the 2031 GSW and MIN seconds. DET gets the later pick.');
