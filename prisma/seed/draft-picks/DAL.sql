INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'DAL', 'DAL', 9, 'AVAILABLE', NULL),
    (2026, 2, 'DAL', 'OKC', 37, 'AVAILABLE', NULL),
    (2027, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'DAL keeps No. 1–2 and sends the 2028 MIA second to CHA instead. No. 3–30 goes to CHA.'),
    (2027, 2, 'DAL', NULL, NULL, 'UNRESOLVED',
        'WAS receives the earlier of the 2027 BKN and DAL seconds. DET receives the later pick.'),
    (2028, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'OKC may swap its 2028 first for the 2028 DAL first. DAL receives the later pick if OKC exercises the swap.'),
    (2028, 2, 'DAL', 'LAC', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'DAL', NULL, NULL, 'UNRESOLVED',
        'HOU receives the two earliest 2029 HOU, DAL and PHX firsts. BKN receives the latest.'),
    (2029, 2, 'DAL', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'DAL gets the later of the 2030 DAL and SAS firsts. SAS may swap the earlier one for the 2030 MIN first at No. 2–30. MIN keeps No. 1, or receives the later of its first and the first remaining with SAS.'),
    (2030, 2, 'DAL', 'BKN', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'DAL', 'DAL', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'DAL', 'DET', NULL, 'AVAILABLE', NULL);
