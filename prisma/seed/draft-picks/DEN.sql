INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'DEN', 'DEN', 26, 'AVAILABLE', NULL),
    (2026, 2, 'DEN', 'CHI', 56, 'AVAILABLE', NULL),
    (2027, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'At legacy No. 6–30, OKC gets the two earliest of the DEN, LAC and OKC firsts and LAC gets the latest. At legacy No. 1–5, DEN keeps its pick and rolls the obligation to 2028. OKC then gets the earlier LAC/OKC first, and LAC gets the later one.'),
    (2027, 2, 'DEN', 'UTA', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'If the 2027 DEN first was protected, legacy No. 6–30 goes to OKC and legacy No. 1–5 rolls the obligation to the 2029 DEN first. Otherwise DEN keeps its 2028 first.'),
    (2028, 2, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'DEN keeps legacy No. 31–33 and sends legacy No. 34–60 to WAS.'),
    (2029, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'DEN keeps legacy No. 1–5. At legacy No. 6–30, OKC gets this first if the first obligation is still outstanding or if that obligation conveyed in 2027. If the first obligation conveyed in 2028, DEN keeps this pick. If the first obligation expires in 2029, the DEN second goes to OKC.'),
    (2029, 2, 'DEN', NULL, NULL, 'UNRESOLVED',
        'To CHA if DEN has satisfied the earlier of its two first-round obligations to OKC by 2029. Otherwise the 2029 DEN second goes to OKC.'),
    (2030, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'The second first-round obligation can convey at least two drafts after the first obligation conveys. At legacy No. 6–30, OKC gets this first only if the first obligation conveyed by 2028 and the second is still outstanding. DEN keeps legacy No. 1–5. The second obligation expires in 2030, and OKC holds the DEN second in either case.'),
    (2030, 2, 'DEN', 'OKC', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'DEN', 'DEN', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'DEN', 'CHI', NULL, 'AVAILABLE', NULL);
