INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'DEN', 'DEN', 26, 'AVAILABLE', NULL),
    (2026, 2, 'DEN', 'CHI', 56, 'AVAILABLE', NULL),
    (2027, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'If the 2027 DEN first is No. 6–30, OKC gets the two earliest 2027 OKC/DEN/LAC firsts and LAC gets the latest. At No. 1–5, DEN keeps its pick, OKC gets the earlier OKC/LAC first and LAC gets the later one. A protected DEN first rolls to 2028.'),
    (2027, 2, 'DEN', 'UTA', NULL, 'AVAILABLE', NULL),
    (2028, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'If the 2027 DEN first was protected, No. 6–30 goes to OKC and No. 1–5 rolls the obligation to the 2029 DEN first. Otherwise DEN keeps its 2028 first.'),
    (2028, 2, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'DEN keeps No. 31–33 and sends No. 34–60 to WAS.'),
    (2029, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'No. 1–5 stays with DEN. No. 6–30 goes to OKC if the first DEN obligation rolled from 2028 or if it conveyed in 2027 and the second obligation is due. If it conveyed in 2028, DEN keeps this first. If the first obligation expires here, the 2029 DEN second goes to OKC.'),
    (2029, 2, 'DEN', NULL, NULL, 'UNRESOLVED',
        'To CHA if DEN has satisfied the earlier of its two first-round obligations to OKC by 2029. Otherwise the 2029 DEN second goes to OKC.'),
    (2030, 1, 'DEN', 'DEN', NULL, 'UNRESOLVED',
        'DEN owes No. 6–30 to OKC only if the first DEN obligation conveyed by 2028 and the second remains outstanding. DEN keeps No. 1–5. The second obligation expires in 2030. OKC also holds the 2030 DEN second.'),
    (2030, 2, 'DEN', 'OKC', NULL, 'AVAILABLE',
        'OKC receives the 2030 DEN second whether the second DEN first-round obligation conveys or expires.'),
    (2031, 1, 'DEN', 'DEN', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'DEN', 'CHI', NULL, 'AVAILABLE', NULL);
