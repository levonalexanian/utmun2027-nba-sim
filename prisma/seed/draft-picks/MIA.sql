INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'MIA', 'MIA', 13, 'AVAILABLE', NULL),
    (2026, 2, 'MIA', 'SAS', 44, 'AVAILABLE', NULL),
    (2027, 1, 'MIA', 'MIA', NULL, 'UNRESOLVED',
        'MIA keeps No. 1–14 and owes CHA its unprotected 2028 first instead. No. 15–30 goes to CHA.'),
    (2027, 2, 'MIA', NULL, NULL, 'UNRESOLVED',
        'Order the 2027 OKC, HOU, IND and MIA seconds. The first goes to PHI, second to NOP and third to NYK. Compare the fourth with the 2027 SAS second: SAS gets the earlier and MIA the later. See the 2027 PHI second for the disputed WAS claim.'),
    (2028, 1, 'MIA', 'MIA', NULL, 'UNRESOLVED',
        'To CHA unprotected if MIA kept its 2027 first at No. 1–14. Otherwise MIA keeps its 2028 first.'),
    (2028, 2, 'MIA', NULL, NULL, 'UNRESOLVED',
        'CHA receives the 2028 MIA second if DAL keeps its top-two 2027 first. Otherwise it enters the DET pool. Pool the 2028 DET second at No. 31–55, the later 2028 CHA/LAC second, the 2028 NYK second and the 2028 MIA second if the 2027 DAL first conveys to CHA. UTA gets the latest eligible second and DET keeps the rest.'),
    (2029, 1, 'MIA', 'MIA', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'MIA', NULL, NULL, 'UNRESOLVED',
        'CHA gets the earlier of the 2029 ATL and MIA seconds. OKC gets the later pick.'),
    (2030, 1, 'MIA', 'MIA', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'MIA', 'OKC', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'MIA', 'MIA', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'MIA', NULL, NULL, 'UNRESOLVED',
        'WAS gets the earlier 2031 IND/MIA second. Compare the later one with the 2031 MEM second: MEM gets the earlier of those two and IND the later.');
