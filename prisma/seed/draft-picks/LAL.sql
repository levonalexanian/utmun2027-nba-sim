WITH assets("draftYear", "round", "owner", "number", "status", "notes") AS (
    VALUES
        (2026, 1, 'LAL', 25, 'AVAILABLE', NULL),
        (2026, 2, 'GSW', 54, 'AVAILABLE', NULL),
        (2027, 1, 'LAL', NULL, 'UNRESOLVED',
            'LAL keeps No. 1–4. Otherwise convey to MEM. If protected, send LAL''s 2027 second to MEM.'),
        (2027, 2, NULL, NULL, 'UNRESOLVED',
            'To BKN if the 2027 LAL first conveys to MEM. Otherwise to MEM. Never both.'),
        (2028, 1, 'LAL', NULL, 'AVAILABLE', NULL),
        (2028, 2, NULL, NULL, 'UNRESOLVED',
            'Pool with WAS''s 2028 second. Earlier to ORL and later to WAS.'),
        (2029, 1, 'DAL', NULL, 'AVAILABLE', NULL),
        (2029, 2, 'MEM', NULL, 'AVAILABLE', NULL),
        (2030, 1, 'LAL', NULL, 'AVAILABLE', NULL),
        (2030, 2, 'BKN', NULL, 'AVAILABLE', NULL),
        (2031, 1, 'LAL', NULL, 'AVAILABLE', NULL),
        (2031, 2, 'BKN', NULL, 'AVAILABLE', NULL)
)
INSERT INTO "DraftPick" (
    "draftYear", "round", "originalTeamId", "ownerTeamId",
    "originalPickNumber", "status", "protectionNotes"
)
SELECT
    a."draftYear", a."round", (SELECT "id" FROM "Team" WHERE "abbreviation" = 'LAL'),
    (SELECT "id" FROM "Team" WHERE "abbreviation" = a."owner"),
    a."number", a."status", a."notes"
FROM assets a
WHERE true
ON CONFLICT ("draftYear", "round", "originalTeamId") DO NOTHING;
