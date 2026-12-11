INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'WAS', 'WAS', 1, 'AVAILABLE', NULL),
    (2026, 2, 'WAS', 'NYK', 31, 'AVAILABLE', NULL),
    (2027, 1, 'WAS', 'WAS', NULL, 'AVAILABLE',
        'WAS owns its 2027 first. Its original pick cannot be No. 1 on the committee draft board.'),
    (2027, 2, 'WAS', 'NYK', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'WAS', 'WAS', NULL, 'UNRESOLVED',
        'See 2028 BKN round 1 for the linked terms.'),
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
