-- https://www.nba.com/stats/player/203552
-- https://www.basketball-reference.com/players/c/curryse01.html
-- https://www.salaryswish.com/players/seth-curry

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'seth-curry', 203552, 'Seth Curry', 'SG', 'PG',
    73, 185, '1990-08-23', 'USA', 'Duke', 'Santa Cruz Warriors',
    NULL, NULL, 12, '31', 2777830
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 64, 64, 2135, 960, 200, 21, 179, 230, 53, 14, 109, 148,
        360, 739, 158, 374, 82, 94, 0.615, 0.594, 0.185, 13.7, 4.2, -0.6, 0.8),
    ('BKN', 2021, 19, 19, 569, 284, 49, 4, 45, 49, 17, 3, 25, 47,
        104, 211, 58, 124, 18, 21, 0.645, 0.630, 0.185, 14.6, 1.3, 0.7, 0.4),
    ('PHI', 2021, 45, 45, 1566, 676, 151, 17, 134, 181, 36, 11, 84, 101,
        256, 528, 100, 250, 64, 73, 0.603, 0.580, 0.185, 13.3, 2.9, -1, 0.4),
    ('BKN', 2022, 61, 7, 1211, 561, 100, 13, 87, 99, 36, 7, 51, 96,
        208, 449, 94, 232, 51, 55, 0.593, 0.568, 0.192, 12.3, 1.8, -2.1, 0),
    ('TOT', 2023, 44, 4, 616, 226, 68, 18, 50, 44, 22, 6, 21, 39,
        80, 204, 38, 108, 28, 31, 0.519, 0.485, 0.168, 9.9, 0.5, -3.3, -0.2),
    ('CHA', 2023, 8, 1, 159, 72, 16, 3, 13, 14, 5, 3, 5, 7,
        26, 59, 9, 28, 11, 12, 0.560, 0.517, 0.193, 13.5, 0.2, -1.1, 0),
    ('DAL', 2023, 36, 3, 457, 154, 52, 15, 37, 30, 17, 3, 16, 32,
        54, 145, 29, 80, 17, 19, 0.502, 0.472, 0.159, 8.6, 0.3, -4, -0.2),
    ('CHA', 2024, 68, 14, 1062, 444, 113, 24, 89, 60, 27, 7, 32, 59,
        164, 343, 83, 182, 33, 39, 0.616, 0.599, 0.157, 12.2, 1.8, -1.7, 0.1),
    ('GSW', 2025, 10, 0, 133, 71, 12, 4, 8, 10, 3, 0, 2, 7,
        24, 49, 12, 25, 11, 12, 0.654, 0.612, 0.180, 16, 0.4, 0.2, 0.1);
