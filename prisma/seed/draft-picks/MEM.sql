INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'MEM', 'MEM', 3, 'AVAILABLE', NULL),
    (2026, 2, 'MEM', 'LAC', 36, 'AVAILABLE', NULL),
    (2027, 1, 'MEM', 'MEM', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'MEM', 'HOU', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'MEM', 'MEM', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'MEM', 'BKN', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'MEM', 'MEM', NULL, 'UNRESOLVED',
        'MEM may swap its 2029 first for the 2029 ORL first at legacy No. 3–30. If the ORL first is at legacy No. 1–2, it keeps its first and sends its 2029 second to MEM.'),
    (2029, 2, 'MEM', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'MEM', 'MEM', NULL, 'UNRESOLVED',
        'WAS gets the earlier 2030 WAS/PHX first. MEM gets the earlier of its own first and the remaining WAS/PHX first. PHX gets the latest of all three.'),
    (2030, 2, 'MEM', 'MEM', NULL, 'UNRESOLVED',
        'MEM keeps legacy No. 31–50. Legacy No. 51–60 goes to MIN.'),
    (2031, 1, 'MEM', 'MEM', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'MEM', NULL, NULL, 'UNRESOLVED',
        'WAS gets the earlier 2031 IND/MIA second. Compare the later one with the 2031 MEM second: MEM gets the earlier of those two and IND the later.');
