INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd", "openingSalaryCost"
)
VALUES (
    'lebron-james', 2544, 'LeBron James', 'SF', 'PF',
    81, 250, '1984-12-30', 'USA', 'St. Vincent–St. Mary High School',
    2003, 1, 23, '23', 52627153, 4
)
ON CONFLICT ("slug") DO NOTHING;

WITH stats(
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) AS (
    VALUES
        (2021, 56, 56, 2084, 1695, 459, 63, 396, 349, 73, 59, 196, 121,
            640, 1221, 161, 448, 254, 336, 0.619, 0.590, 0.323, 26.2, 7.5, 7.6, 5.1),
        (2022, 55, 54, 1954, 1590, 457, 65, 392, 375, 50, 32, 178, 88,
            609, 1219, 121, 377, 251, 327, 0.583, 0.549, 0.333, 23.9, 5.6, 6.0, 3.9),
        (2023, 71, 71, 2504, 1822, 518, 61, 457, 589, 89, 38, 245, 78,
            685, 1269, 149, 363, 303, 404, 0.630, 0.599, 0.292, 23.7, 8.5, 6.4, 5.3),
        (2024, 70, 70, 2444, 1710, 546, 72, 474, 575, 70, 39, 260, 99,
            651, 1270, 149, 396, 259, 331, 0.604, 0.571, 0.301, 22.7, 7.7, 5.6, 4.7),
        (2025, 60, 60, 1989, 1256, 364, 43, 321, 432, 72, 35, 179, 81,
            473, 919, 77, 243, 233, 316, 0.594, 0.557, 0.272, 20.8, 5.4, 3.5, 2.8)
)
INSERT INTO "HistoricalSeasonStat" (
    "playerId", "teamCode", "teamId",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
)
SELECT
    (SELECT "id" FROM "Player" WHERE "slug" = 'lebron-james'),
    'LAL', (SELECT "id" FROM "Team" WHERE "abbreviation" = 'LAL'), stats.*
FROM stats
WHERE true
ON CONFLICT ("playerId", "seasonYear", "teamCode") DO NOTHING;

INSERT INTO "PlayerRating" (
    "playerId", "basis", "offense", "defense", "shooting",
    "playmaking", "rebounding", "durability", "overall"
)
VALUES ((SELECT "id" FROM "Player" WHERE "slug" = 'lebron-james'), 'NBA_STATS', 79, 75, 79, 86, 67, 86, 78)
ON CONFLICT ("playerId") DO NOTHING;

INSERT INTO "PlayerContract" ("playerId", "status", "salaryCost", "startSeasonYear")
SELECT p."id", 'ACTIVE', p."openingSalaryCost", 2026
FROM "Player" p
WHERE p."slug" = 'lebron-james'
  AND NOT EXISTS (SELECT 1 FROM "OpeningRosterSpot" o WHERE o."playerId" = p."id")
ON CONFLICT ("playerId") DO NOTHING;

INSERT INTO "RosterSpot" ("playerId", "teamId", "rotationOrder", "isStarter")
SELECT p."id", (SELECT "id" FROM "Team" WHERE "abbreviation" = 'LAL'), 1, 1
FROM "Player" p
WHERE p."slug" = 'lebron-james'
  AND NOT EXISTS (SELECT 1 FROM "OpeningRosterSpot" o WHERE o."playerId" = p."id")
ON CONFLICT ("playerId") DO NOTHING;

INSERT INTO "OpeningRosterSpot" ("playerId", "teamId", "rotationOrder", "isStarter")
VALUES (
    (SELECT "id" FROM "Player" WHERE "slug" = 'lebron-james'),
    (SELECT "id" FROM "Team" WHERE "abbreviation" = 'LAL'), 1, 1
)
ON CONFLICT ("playerId") DO NOTHING;
