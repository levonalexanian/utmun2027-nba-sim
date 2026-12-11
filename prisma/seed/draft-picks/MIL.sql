INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'MIL', 'MIL', 10, 'AVAILABLE', NULL),
    (2026, 2, 'MIL', 'BOS', 40, 'AVAILABLE', NULL),
    (2027, 1, 'MIL', NULL, NULL, 'UNRESOLVED',
        'NOP gets the earlier of the 2027 MIL and NOP firsts. ATL gets the later pick at No. 5–30. If both are top four, NOP gets both.'),
    (2027, 2, 'MIL', 'MIL', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'MIL', 'MIL', NULL, 'UNRESOLVED',
        'POR gets the earlier 2028 MIL/POR first. WAS may swap its first remaining from the 2028 WAS/PHX/BKN/PHI rights for the later MIL/POR first. MIL receives the residual pick.'),
    (2028, 2, 'MIL', 'PHI', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'MIL', NULL, NULL, 'UNRESOLVED',
        'Order the 2029 BOS, MIL and POR firsts. POR receives the earliest and latest picks. WAS receives the middle pick.'),
    (2029, 2, 'MIL', NULL, NULL, 'UNRESOLVED',
        'DET gets the two earliest 2029 DET, MIL and NYK seconds. CHI gets the latest.'),
    (2030, 1, 'MIL', 'MIL', NULL, 'UNRESOLVED',
        'POR may swap its 2030 first for the 2030 MIL first. POR gets the earlier pick and MIL gets the later pick.'),
    (2030, 2, 'MIL', 'ORL', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'MIL', 'MIL', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'MIL', 'CHA', NULL, 'AVAILABLE', NULL);
