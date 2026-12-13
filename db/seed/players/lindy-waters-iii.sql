-- https://www.nba.com/stats/player/1630322
-- https://www.basketball-reference.com/players/w/waterli01.html
-- https://www.salaryswish.com/players/lindy-waters-iii
-- https://www.nba.com/thunder/news/waters-two-way-220210
-- https://basketball.realgm.com/player/Lindy-Waters-III/Summary/89389

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'lindy-waters-iii', 1630322, 'Lindy Waters III', 'SG', NULL,
    77, 210, '1997-07-28', 'USA', 'Oklahoma State', 'Oklahoma City Blue',
    2020, NULL, 5, '43', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 25, 1, 465, 199, 73, 6, 67, 24, 19, 8, 11, 31,
        71, 175, 53, 146, 4, 5, 0.562, 0.557, 0.175, 13, 0.8, -1.6, 0.1),
    ('OKC', 2022, 41, 0, 531, 214, 75, 16, 59, 28, 14, 11, 10, 42,
        70, 178, 58, 162, 16, 20, 0.573, 0.556, 0.155, 11.8, 1.1, 0.1, 0.3),
    ('OKC', 2023, 38, 0, 280, 137, 40, 7, 33, 24, 5, 7, 7, 23,
        49, 104, 37, 85, 2, 2, 0.653, 0.649, 0.173, 15.3, 0.9, 1.9, 0.3),
    ('TOT', 2024, 52, 9, 778, 256, 110, 20, 90, 52, 27, 11, 20, 62,
        92, 249, 64, 186, 8, 11, 0.504, 0.498, 0.148, 8.8, 1, -2.8, -0.2),
    ('DET', 2024, 14, 0, 123, 47, 14, 4, 10, 10, 5, 1, 3, 7,
        16, 44, 15, 38, 0, 0, 0.534, 0.534, 0.161, 11, 0.2, -1.2, 0),
    ('GSW', 2024, 38, 9, 655, 209, 96, 16, 80, 42, 22, 10, 17, 55,
        76, 205, 49, 148, 8, 11, 0.498, 0.490, 0.146, 8.4, 0.8, -3.1, -0.2),
    ('SAS', 2025, 40, 0, 285, 95, 29, 3, 26, 19, 6, 1, 7, 24,
        33, 88, 27, 79, 2, 3, 0.532, 0.528, 0.142, 7.5, 0.4, -3.2, -0.1);
