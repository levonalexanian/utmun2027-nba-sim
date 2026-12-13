INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'SAC', 'SAC', 7, 'AVAILABLE', NULL),
    (2026, 2, 'SAC', 'SAC', 34, 'AVAILABLE', NULL),
    (2027, 1, 'SAC', 'SAC', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'SAC', NULL, NULL, 'UNRESOLVED',
        'Both 2027 CHA and SAC seconds go to OKC if the 2027 SAS first is legacy No. 1–16. SAC gets both seconds if the SAS first is legacy No. 17–30.'),
    (2028, 1, 'SAC', 'SAC', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'SAC', 'POR', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'SAC', 'SAC', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'SAC', 'HOU', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'SAC', 'SAC', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'SAC', 'SAS', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'SAC', 'SAC', NULL, 'UNRESOLVED',
        'SAS may swap its 2031 first for the 2031 SAC first. SAC gets the later pick.'),
    (2031, 2, 'SAC', 'SAS', NULL, 'AVAILABLE', NULL);
