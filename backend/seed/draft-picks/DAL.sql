INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'DAL', 'DAL', 9, 'AVAILABLE', NULL),
    (2026, 2, 'DAL', 'OKC', 37, 'AVAILABLE', NULL),
    (2027, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'DAL keeps legacy No. 1–2 and sends the 2028 MIA second to CHA instead. Legacy No. 3–30 goes to CHA.'),
    (2027, 2, 'DAL', NULL, NULL, 'UNRESOLVED',
        'WAS receives the earlier of the 2027 BKN and DAL seconds. DET receives the later pick.'),
    (2028, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'OKC may swap its 2028 first for the 2028 DAL first. DAL receives the later pick if OKC exercises the swap.'),
    (2028, 2, 'DAL', 'LAC', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'DAL', NULL, NULL, 'UNRESOLVED',
        'HOU receives the two earliest 2029 HOU, DAL and PHX firsts. BKN receives the latest.'),
    (2029, 2, 'DAL', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'DAL', 'DAL', NULL, 'UNRESOLVED',
        'DAL takes the later of the DAL/SAS firsts. SAS holds the earlier and may swap it for the MIN first if MIN is at legacy No. 2–30 and earlier than the pick SAS holds. If SAS swaps, MIN receives that DAL/SAS pick. If MIN is at legacy No. 1 or SAS leaves the MIN pick in place, MIN keeps its own first.'),
    (2030, 2, 'DAL', 'BKN', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'DAL', 'DAL', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'DAL', 'DET', NULL, 'AVAILABLE', NULL);
