INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'ATL', 'SAS', 20, 'AVAILABLE', NULL),
    (2026, 2, 'ATL', 'DEN', 49, 'AVAILABLE', NULL),
    (2027, 1, 'ATL', 'SAS', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'ATL', 'ATL', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'ATL', 'ATL', NULL, 'UNRESOLVED',
        'UTA gets the earlier 2028 UTA/CLE first. Compare the later one with the 2028 ATL first: ATL gets the earlier of those two and CLE the later.'),
    (2028, 2, 'ATL', 'BKN', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'ATL', 'ATL', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'ATL', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2029 ATL and MIA seconds. OKC gets the later pick.'),
    (2030, 1, 'ATL', 'ATL', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'ATL', 'ATL', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'ATL', 'ATL', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'ATL', 'ATL', NULL, 'UNRESOLVED',
        'If the 2031 HOU second is legacy No. 31–55, ATL gets the earlier 2031 ATL/HOU second and HOU gets the later one. At legacy No. 56–60, the HOU second goes to BOS and ATL keeps its own.');
