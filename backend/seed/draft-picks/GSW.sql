INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'GSW', 'GSW', 11, 'AVAILABLE', NULL),
    (2026, 2, 'GSW', 'MIA', 41, 'AVAILABLE', NULL),
    (2027, 1, 'GSW', 'GSW', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'GSW', NULL, NULL, 'UNRESOLVED',
        'See 2027 PHI round 2 for the linked terms.'),
    (2028, 1, 'GSW', 'GSW', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'GSW', 'PHI', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'GSW', 'GSW', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'GSW', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'GSW', 'GSW', NULL, 'UNRESOLVED',
        'GSW keeps legacy No. 1–20 and sends its 2030 second to DAL instead. Legacy No. 21–30 goes to DAL.'),
    (2030, 2, 'GSW', 'GSW', NULL, 'UNRESOLVED',
        'To DAL if GSW keeps its first at legacy No. 1–20 in 2030. Otherwise GSW keeps its second.'),
    (2031, 1, 'GSW', 'GSW', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'GSW', NULL, NULL, 'UNRESOLVED',
        'CHI gets the earlier of the 2031 GSW and MIN seconds. DET gets the later pick.');
