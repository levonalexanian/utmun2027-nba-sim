INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'ORL', 'CHA', 18, 'AVAILABLE', NULL),
    (2026, 2, 'ORL', 'ORL', 46, 'AVAILABLE', NULL),
    (2027, 1, 'ORL', 'ORL', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'ORL', NULL, NULL, 'UNRESOLVED',
        'UTA receives the earlier of the 2027 BOS and ORL seconds. CHA receives the later pick.'),
    (2028, 1, 'ORL', 'POR', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'ORL', 'CHA', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'ORL', 'ORL', NULL, 'UNRESOLVED',
        'MEM may swap its 2029 first for the 2029 ORL first at legacy No. 3–30. If the ORL first is at legacy No. 1–2, it keeps its first and sends its 2029 second to MEM.'),
    (2029, 2, 'ORL', 'ORL', NULL, 'UNRESOLVED',
        'To MEM if the 2029 ORL first is protected at legacy No. 1–2. Otherwise ORL keeps its second.'),
    (2030, 1, 'ORL', 'MEM', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'ORL', 'ORL', NULL, 'UNRESOLVED',
        'ORL may swap its 2030 second for the 2030 NOP second. NOP gets the later pick.'),
    (2031, 1, 'ORL', 'ORL', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'ORL', NULL, NULL, 'UNRESOLVED',
        'ORL gets the earlier of the 2031 ORL and NOP seconds. OKC gets the later pick.');
