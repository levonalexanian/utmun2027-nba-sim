INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'WAS', 'WAS', 1, 'AVAILABLE', NULL),
    (2026, 2, 'WAS', 'NYK', 31, 'AVAILABLE', NULL),
    (2027, 1, 'WAS', 'WAS', NULL, 'AVAILABLE',
        'WAS owns its 2027 first and cannot receive No. 1.'),
    (2027, 2, 'WAS', 'NYK', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'WAS', 'WAS', NULL, 'UNRESOLVED',
        'PHI keeps its 2028 first at No. 1–8. At No. 9–30, BKN holds it along with its own. BKN may swap its own or the conveyed PHI first for the 2028 PHX first, then a BKN or PHX first it holds for the 2028 NYK first. WAS may swap its 2028 first for the pick left with PHX, then for the later 2028 MIL/POR first.'),
    (2028, 2, 'WAS', NULL, NULL, 'UNRESOLVED',
        'Pool the 2028 LAL and WAS seconds. Earlier to ORL and later to WAS.'),
    (2029, 1, 'WAS', 'WAS', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'WAS', NULL, NULL, 'UNRESOLVED',
        'IND gets the earlier of the 2029 IND and WAS seconds. POR gets the later pick.'),
    (2030, 1, 'WAS', 'WAS', NULL, 'UNRESOLVED',
        'WAS gets the earlier 2030 WAS/PHX first. MEM may swap its 2030 first for the later WAS/PHX first. PHX gets the remaining pick.'),
    (2030, 2, 'WAS', 'PHI', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'WAS', 'WAS', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'WAS', 'WAS', NULL, 'AVAILABLE', NULL);
