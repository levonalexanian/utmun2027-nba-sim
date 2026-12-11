INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'LAC', 'OKC', 12, 'AVAILABLE', NULL),
    (2026, 2, 'LAC', 'BKN', 43, 'AVAILABLE', NULL),
    (2027, 1, 'LAC', 'LAC', NULL, 'UNRESOLVED',
        'If the 2027 DEN first is No. 6–30, OKC gets the two earliest 2027 OKC/DEN/LAC firsts and LAC gets the latest. At No. 1–5, DEN keeps its pick, OKC gets the earlier OKC/LAC first and LAC gets the later one.'),
    (2027, 2, 'LAC', 'UTA', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'LAC', 'PHI', NULL, 'AVAILABLE', NULL),
    (2028, 2, 'LAC', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2028 CHA and LAC seconds. Pool the 2028 DET second at No. 31–55, the later 2028 CHA/LAC second, the 2028 NYK second and the 2028 MIA second if the 2027 DAL first conveys to CHA. UTA gets the latest eligible second and DET keeps the rest.'),
    (2029, 1, 'LAC', 'LAC', NULL, 'UNRESOLVED',
        'PHI may swap its 2029 first for the 2029 LAC first at No. 4–30. LAC keeps No. 1–3.'),
    (2029, 2, 'LAC', 'SAS', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'LAC', 'LAC', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'LAC', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2030 UTA and LAC seconds. UTA gets the later pick.'),
    (2031, 1, 'LAC', 'LAC', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'LAC', 'LAC', NULL, 'AVAILABLE', NULL);
