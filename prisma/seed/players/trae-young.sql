-- https://www.nba.com/stats/player/1629027?PerMode=Totals
-- https://www.basketball-reference.com/players/y/youngtr01.html
-- https://www.salaryswish.com/players/trae-young

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'trae-young', 1629027, 'Trae Young', 'PG', NULL,
    74, 164, '1998-09-19', 'USA', 'Oklahoma', 'Oklahoma',
    2018, 5, 8, '3', 45999660
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 76, 76, 2652, 2155, 284, 50, 234, 737, 72, 7, 303, 128,
        711, 1544, 233, 610, 500, 553, 0.603, 0.536, 0.344, 25.4, 10.0, 5.2, 4.8),
    ('ATL', 2022, 73, 73, 2541, 1914, 217, 56, 161, 741, 80, 9, 300, 104,
        597, 1390, 154, 460, 566, 639, 0.573, 0.485, 0.326, 22.0, 6.7, 3.3, 3.4),
    ('ATL', 2023, 54, 54, 1942, 1389, 149, 23, 126, 583, 72, 11, 235, 109,
        433, 1008, 175, 469, 348, 407, 0.585, 0.516, 0.305, 20.3, 4.6, 2.6, 2.2),
    ('ATL', 2024, 76, 76, 2739, 1841, 236, 36, 200, 880, 91, 12, 355, 145,
        566, 1376, 218, 642, 491, 561, 0.567, 0.491, 0.296, 18.3, 5.7, 0.5, 1.7),
    ('TOT', 2025, 15, 15, 384, 269, 30, 4, 26, 120, 13, 2, 39, 33,
        81, 177, 27, 80, 80, 97, 0.612, 0.534, 0.281, 21.1, 1.4, 2.8, 0.5),
    ('ATL', 2025, 10, 10, 280, 193, 15, 0, 15, 89, 10, 1, 26, 20,
        56, 135, 18, 59, 63, 73, 0.577, 0.481, 0.288, 19.8, 1.0, 1.8, 0.3),
    ('WAS', 2025, 5, 5, 104, 76, 15, 4, 11, 31, 3, 1, 13, 13,
        25, 42, 9, 21, 17, 24, 0.723, 0.702, 0.263, 24.5, 0.4, 5.6, 0.2);
