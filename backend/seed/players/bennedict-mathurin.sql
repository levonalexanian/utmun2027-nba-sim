-- https://www.nba.com/stats/player/1631097
-- https://www.basketball-reference.com/players/m/mathube01.html
-- https://www.salaryswish.com/players/bennedict-mathurin

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bennedict-mathurin', 1631097, 'Bennedict Mathurin', 'SG', 'SF',
    77, 210, '2002-06-19', 'Canada', 'Arizona', 'Arizona',
    2022, 6, 4, '9', 9187573
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2022, 78, 17, 2222, 1302, 318, 87, 231, 116, 48, 13, 152, 162,
        413, 951, 100, 310, 376, 454, 0.566, 0.487, 0.246, 13.1, 1.8, -3.7, -1),
    ('IND', 2023, 59, 19, 1538, 856, 234, 60, 174, 119, 35, 14, 97, 117,
        296, 663, 80, 214, 184, 224, 0.562, 0.507, 0.234, 13, 1.4, -3.4, -0.6),
    ('IND', 2024, 72, 49, 2149, 1156, 383, 87, 296, 136, 47, 24, 135, 162,
        391, 853, 98, 288, 276, 332, 0.579, 0.516, 0.228, 13.6, 3, -2.9, -0.5),
    ('TOT', 2025, 54, 25, 1620, 949, 293, 55, 238, 129, 43, 13, 118, 137,
        291, 677, 75, 238, 292, 336, 0.575, 0.485, 0.252, 14.7, 2.1, -2.5, -0.2),
    ('IND', 2025, 28, 24, 891, 497, 151, 22, 129, 63, 17, 4, 64, 76,
        155, 358, 58, 156, 129, 146, 0.589, 0.514, 0.232, 12.6, 0.7, -2.8, -0.2),
    ('LAC', 2025, 26, 1, 729, 452, 142, 33, 109, 66, 26, 9, 54, 61,
        136, 319, 17, 82, 163, 190, 0.561, 0.453, 0.278, 17.2, 1.4, -2.1, 0);
