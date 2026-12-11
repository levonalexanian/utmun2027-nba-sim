INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'NOP', 'ATL', 8, 'AVAILABLE', NULL),
    (2026, 2, 'NOP', 'CHI', 38, 'AVAILABLE', NULL),
    (2027, 1, 'NOP', NULL, NULL, 'UNRESOLVED',
        'NOP gets the earlier of the 2027 MIL and NOP firsts. ATL gets the later pick at legacy No. 5–30. If both are at legacy No. 1–4, NOP gets both.'),
    (2027, 2, 'NOP', NULL, NULL, 'UNRESOLVED',
        'CHA receives the earlier of the 2027 POR and NOP seconds. POR keeps the later pick at legacy No. 31–55 and sends it to HOU at legacy No. 56–60.'),
    (2028, 1, 'NOP', 'NOP', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'NOP', 'SAS', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'NOP', 'NOP', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'NOP', 'SAS', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'NOP', 'NOP', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'NOP', 'NOP', NULL, 'UNRESOLVED',
        'ORL may swap its 2030 second for the 2030 NOP second. NOP gets the later pick.'),
    (2031, 1, 'NOP', 'NOP', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'NOP', NULL, NULL, 'UNRESOLVED',
        'ORL gets the earlier of the 2031 ORL and NOP seconds. OKC gets the later pick.');
