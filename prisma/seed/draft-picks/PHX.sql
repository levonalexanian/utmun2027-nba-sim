INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'PHX', 'MEM', 16, 'AVAILABLE', NULL),
    (2026, 2, 'PHX', 'DAL', 48, 'AVAILABLE', NULL),
    (2027, 1, 'PHX', 'HOU', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'PHX', NULL, NULL, 'UNRESOLVED',
        'See 2027 PHI round 2 for the linked terms.'),
    (2028, 1, 'PHX', 'PHX', NULL, 'UNRESOLVED',
        'See 2028 BKN round 1 for the linked terms.'),
    (2028, 2, 'PHX', NULL, NULL, 'UNRESOLVED',
        'IND gets the earlier of the 2028 IND and PHX seconds. NYK gets the later pick.'),
    (2029, 1, 'PHX', NULL, NULL, 'UNRESOLVED',
        'HOU receives the two earliest 2029 HOU, DAL and PHX firsts. BKN receives the latest.'),
    (2029, 2, 'PHX', 'PHX', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'PHX', 'PHX', NULL, 'UNRESOLVED',
        'WAS gets the earlier 2030 WAS/PHX first. MEM gets the earlier of its own first and the remaining WAS/PHX first. PHX gets the latest of all three.'),
    (2030, 2, 'PHX', NULL, NULL, 'UNRESOLVED',
        'PHI gets the earlier of the 2030 PHX and POR seconds. WAS gets the later pick.'),
    (2031, 1, 'PHX', 'MEM', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'PHX', 'CHA', NULL, 'AVAILABLE', NULL);
