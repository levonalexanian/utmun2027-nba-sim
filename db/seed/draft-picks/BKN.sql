INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status", "protectionNotes"
) VALUES
    (2026, 1, 'BKN', 'BKN', 6, 'AVAILABLE', NULL),
    (2026, 2, 'BKN', 'BKN', 33, 'AVAILABLE', NULL),
    (2027, 1, 'BKN', 'BKN', NULL, 'UNRESOLVED',
        'HOU may swap its 2027 first for the 2027 BKN first. BKN receives the later pick if HOU exercises the swap.'),
    (2027, 2, 'BKN', NULL, NULL, 'UNRESOLVED',
        'WAS receives the earlier of the 2027 BKN and DAL seconds. DET receives the later pick.'),
    (2028, 1, 'BKN', 'BKN', NULL, 'UNRESOLVED',
        'PHI keeps its first at legacy No. 1–8 and sends BKN its 2028 second. At legacy No. 9–30, the PHI first enters the pool with BKN, PHX and NYK. If the conveyed PHI first ranks third and NYK ranks first or second, BKN takes the earliest and third picks. In all other cases BKN takes the earliest two if PHI conveys, or the earliest one if PHI keeps its pick. If NYK or the conveyed PHI first is later than both BKN and PHX, NYK receives the latest of NYK/BKN/PHX. Otherwise NYK gets the middle of those three. WAS takes the earlier of its own first and the unallocated pick, and PHX gets the later. WAS can then swap for the later MIL/POR first. POR takes the earlier MIL/POR first and MIL keeps the remaining pick. See 2028 PHI round 2 for the fallback.'),
    (2028, 2, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2029, 1, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2029, 2, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 1, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2030, 2, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2031, 1, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL),
    (2031, 2, 'BKN', 'BKN', NULL, 'AVAILABLE', NULL);
