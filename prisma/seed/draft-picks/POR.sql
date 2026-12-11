INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'POR', 'CHI', 15, 'AVAILABLE', NULL),
    (2026, 2, 'POR', 'SAS', 42, 'AVAILABLE', NULL),
    (2027, 1, 'POR', 'POR', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'POR', NULL, NULL, 'UNRESOLVED',
        'CHA receives the earlier of the 2027 POR and NOP seconds. POR keeps the later pick at No. 31–55 and sends it to HOU at No. 56–60.'),
    (2028, 1, 'POR', 'POR', NULL, 'UNRESOLVED',
        'POR gets the earlier 2028 MIL/POR first. WAS may swap its first remaining from the 2028 WAS/PHX/BKN/PHI rights for the later MIL/POR first. MIL receives the residual pick.'),
    (2028, 2, 'POR', 'POR', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'POR', NULL, NULL, 'UNRESOLVED',
        'Order the 2029 BOS, MIL and POR firsts. POR receives the earliest and latest picks. WAS receives the middle pick.'),
    (2029, 2, 'POR', 'MEM', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'POR', 'POR', NULL, 'UNRESOLVED',
        'POR may swap its 2030 first for the 2030 MIL first. POR gets the earlier pick and MIL gets the later pick.'),
    (2030, 2, 'POR', NULL, NULL, 'UNRESOLVED',
        'PHI gets the earlier of the 2030 PHX and POR seconds. WAS gets the later pick.'),
    (2031, 1, 'POR', 'POR', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'POR', 'POR', NULL, 'AVAILABLE', NULL);
