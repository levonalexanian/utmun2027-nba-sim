INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'CHA', 'CHA', 14, 'AVAILABLE', NULL),
    (2026, 2, 'CHA', 'SAC', 45, 'AVAILABLE', NULL),
    (2027, 1, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2027, 2, 'CHA', NULL, NULL, 'UNRESOLVED',
        'Both 2027 CHA and SAC seconds go to OKC if the 2027 SAS first is legacy No. 1–16. SAC gets both seconds if the SAS first is legacy No. 17–30.'),
    (2028, 1, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'CHA', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2028 CHA and LAC seconds. Pool the 2028 DET second at legacy No. 31–55, the later 2028 CHA/LAC second, the 2028 NYK second and the 2028 MIA second if the 2027 DAL first conveys to CHA. UTA gets the latest eligible second and DET keeps the rest.'),
    (2029, 1, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'CHA', 'CHA', NULL, 'UNRESOLVED',
        'CHA keeps legacy No. 31–55. Legacy No. 56–60 goes to BOS.'),
    (2031, 1, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'CHA', 'CHA', NULL, 'AVAILABLE', NULL);
