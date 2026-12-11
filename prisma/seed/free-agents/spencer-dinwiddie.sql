-- https://www.nba.com/stats/player/203915
-- https://www.basketball-reference.com/players/d/dinwisp01.html
-- https://www.salaryswish.com/players/spencer-dinwiddie
-- https://basketball.realgm.com/player/Spencer-Dinwiddie/Summary/30385

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'spencer-dinwiddie', 203915, 'Spencer Dinwiddie', 'PG', 'SG',
    77, 215, '1993-04-06', 'USA', 'Colorado', NULL,
    2014, 38, 11, 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 67, 51, 1980, 919, 279, 45, 234, 346, 44, 13, 104, 150,
        306, 735, 112, 330, 195, 252, 0.5432, 0.4925, 0.214, 15.1, 4.1, 0.3, 1.1),
    ('DAL', 2021, 23, 7, 650, 363, 72, 9, 63, 90, 17, 6, 31, 43,
        121, 243, 42, 104, 79, 109, 0.6238, 0.5844, 0.223, 19, 2.5, 2.9, 0.8),
    ('WAS', 2021, 44, 44, 1330, 556, 207, 36, 171, 256, 27, 7, 73, 107,
        185, 492, 70, 226, 116, 143, 0.5010, 0.4472, 0.21, 13.2, 1.6, -0.9, 0.3),
    ('TOT', 2022, 79, 79, 2725, 1369, 270, 28, 242, 515, 67, 24, 145, 187,
        460, 1050, 181, 490, 268, 330, 0.5727, 0.5243, 0.221, 16, 6.3, 0.7, 1.8),
    ('BKN', 2022, 26, 26, 917, 429, 107, 9, 98, 236, 28, 8, 55, 63,
        144, 356, 43, 149, 98, 123, 0.5230, 0.4649, 0.225, 15.8, 2, 0.2, 0.5),
    ('DAL', 2022, 53, 53, 1808, 940, 163, 19, 144, 279, 39, 16, 90, 124,
        316, 694, 138, 341, 170, 207, 0.5987, 0.5548, 0.219, 16.1, 4.3, 0.9, 1.3),
    ('TOT', 2023, 76, 52, 2152, 795, 205, 30, 175, 356, 51, 22, 91, 138,
        251, 640, 124, 368, 169, 210, 0.5427, 0.4891, 0.166, 11.7, 3.6, -1.9, 0.1),
    ('BKN', 2023, 48, 48, 1474, 604, 158, 26, 132, 288, 38, 9, 62, 86,
        195, 499, 89, 278, 125, 160, 0.5304, 0.4800, 0.186, 13.5, 2.9, -1.3, 0.3),
    ('LAL', 2023, 28, 4, 678, 191, 47, 4, 43, 68, 13, 13, 29, 52,
        56, 141, 35, 90, 44, 50, 0.5859, 0.5213, 0.122, 8, 0.7, -3.2, -0.2),
    ('DAL', 2024, 79, 30, 2136, 872, 209, 18, 191, 349, 70, 17, 102, 121,
        284, 682, 109, 326, 195, 243, 0.5527, 0.4963, 0.179, 13, 3.7, -1.6, 0.2);
