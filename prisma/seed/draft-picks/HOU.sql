INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'HOU', 'PHI', 22, 'AVAILABLE', NULL),
    (2026, 2, 'HOU', 'HOU', 53, 'AVAILABLE', NULL),
    (2027, 1, 'HOU', 'HOU', NULL, 'UNRESOLVED',
        'HOU may swap its 2027 first for the 2027 BKN first. BKN receives the later pick if HOU exercises the swap.'),
    (2027, 2, 'HOU', NULL, NULL, 'UNRESOLVED',
        'Order the 2027 OKC, HOU, IND and MIA seconds. The first goes to PHI, second to NOP and third to NYK. Compare the fourth with the 2027 SAS second: SAS gets the earlier and MIA the later. See the 2027 PHI second for the disputed WAS claim.'),
    (2028, 1, 'HOU', 'HOU', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'HOU', 'HOU', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'HOU', NULL, NULL, 'UNRESOLVED',
        'HOU receives the two earliest 2029 HOU, DAL and PHX firsts. BKN receives the latest.'),
    (2029, 2, 'HOU', 'DAL', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'HOU', 'HOU', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'HOU', 'OKC', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'HOU', 'HOU', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'HOU', 'HOU', NULL, 'UNRESOLVED',
        'If the 2031 HOU second is No. 31–55, ATL gets the earlier 2031 ATL/HOU second and HOU gets the later one. At No. 56–60, the HOU second goes to BOS and ATL keeps its own.');
