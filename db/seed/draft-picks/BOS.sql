INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'BOS', 'BOS', 27, 'AVAILABLE', NULL),
    (2026, 2, 'BOS', 'ATL', 57, 'AVAILABLE', NULL),
    (2027, 1, 'BOS', 'BOS', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'BOS', NULL, NULL, 'UNRESOLVED',
        'UTA receives the earlier of the 2027 BOS and ORL seconds. CHA receives the later pick.'),
    (2028, 1, 'BOS', 'BOS', NULL, 'UNRESOLVED',
        'SAS may swap its 2028 first for the 2028 BOS first at legacy No. 2–30. If the BOS first is at legacy No. 1, BOS keeps it and owes SAS the 2028 BOS second only at legacy No. 31–45.'),
    (2028, 2, 'BOS', 'BOS', NULL, 'UNRESOLVED',
        'Legacy No. 46–60 goes to NYK. At legacy No. 31–45, SAS gets this second if the 2028 BOS first is legacy No. 1. Otherwise BOS keeps it.'),
    (2029, 1, 'BOS', NULL, NULL, 'UNRESOLVED',
        'Order the 2029 BOS, MIL and POR firsts. POR receives the earliest and latest picks. WAS receives the middle pick.'),
    (2029, 2, 'BOS', 'OKC', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'BOS', 'BOS', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'BOS', 'BKN', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'BOS', 'BOS', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'BOS', NULL, NULL, 'UNRESOLVED',
        'UTA gets the earlier of the 2031 BOS and CLE seconds. BOS gets the later pick.');
