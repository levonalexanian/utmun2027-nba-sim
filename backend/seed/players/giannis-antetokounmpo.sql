-- https://www.nba.com/stats/player/203507
-- https://www.basketball-reference.com/players/a/antetgi01.html
-- https://www.salaryswish.com/players/giannis-antetokounmpo

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'giannis-antetokounmpo', 203507, 'Giannis Antetokounmpo', 'PF', NULL,
    83, 243, '1994-12-06', 'Greece', NULL, 'Filathlitikos',
    2013, 15, 13, '34', 54126450
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 67, 67, 2204, 2002, 778, 134, 644, 388, 72, 91, 219, 212,
        689, 1245, 71, 242, 553, 766, 0.633, 0.582, 0.349, 32.1, 12.9, 11.2, 7.4),
    ('MIL', 2022, 63, 63, 2024, 1959, 742, 137, 605, 359, 52, 51, 246, 197,
        707, 1278, 47, 171, 498, 772, 0.605, 0.572, 0.388, 29, 8.6, 8.5, 5.4),
    ('MIL', 2023, 73, 73, 2567, 2222, 841, 196, 645, 476, 87, 79, 250, 210,
        837, 1369, 34, 124, 514, 782, 0.649, 0.624, 0.330, 29.9, 13.2, 9, 7.2),
    ('MIL', 2024, 67, 67, 2289, 2036, 798, 147, 651, 433, 58, 78, 206, 155,
        793, 1319, 14, 63, 436, 707, 0.625, 0.607, 0.352, 30.5, 11.5, 9.5, 6.6),
    ('MIL', 2025, 36, 36, 1039, 993, 352, 98, 254, 196, 34, 24, 115, 86,
        373, 598, 15, 45, 232, 357, 0.658, 0.636, 0.370, 32.6, 5, 9.5, 3);
