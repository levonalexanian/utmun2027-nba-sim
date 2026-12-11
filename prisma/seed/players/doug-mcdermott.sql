-- https://www.nba.com/stats/player/203926
-- https://www.basketball-reference.com/players/m/mcderdo01.html
-- https://www.salaryswish.com/players/doug-mcdermott

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'doug-mcdermott', 203926, 'Doug McDermott', 'SF', 'PF',
    79, 225, '1992-01-03', 'USA', 'Creighton', 'Creighton',
    2014, 11, 12, '7', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 51, 51, 1223, 578, 115, 18, 97, 64, 13, 6, 43, 79,
        215, 465, 108, 256, 40, 51, 0.593, 0.578, 0.183, 11.4, 1.6, -2.5, -0.1),
    ('SAS', 2022, 64, 0, 1314, 654, 138, 23, 115, 91, 13, 6, 58, 118,
        239, 523, 123, 298, 53, 70, 0.590, 0.575, 0.192, 11.1, 1, -3.2, -0.4),
    ('TOT', 2023, 64, 0, 904, 351, 59, 10, 49, 70, 16, 2, 28, 64,
        123, 284, 94, 229, 11, 19, 0.600, 0.599, 0.149, 9.1, 0.9, -3.4, -0.3),
    ('IND', 2023, 18, 0, 204, 75, 11, 2, 9, 13, 5, 0, 4, 16,
        28, 69, 18, 56, 1, 2, 0.537, 0.536, 0.152, 7.7, 0.1, -5.1, -0.2),
    ('SAS', 2023, 46, 0, 700, 276, 48, 8, 40, 57, 11, 2, 24, 48,
        95, 215, 76, 173, 10, 17, 0.620, 0.619, 0.149, 9.5, 0.8, -2.9, -0.2),
    ('SAC', 2024, 42, 3, 342, 147, 22, 3, 19, 7, 4, 2, 6, 30,
        50, 117, 44, 101, 3, 5, 0.617, 0.615, 0.157, 9.5, 0.4, -3.2, -0.1),
    ('SAC', 2025, 29, 0, 439, 164, 37, 7, 30, 22, 6, 4, 13, 28,
        54, 139, 48, 123, 8, 9, 0.574, 0.561, 0.151, 8.6, 0.2, -4.4, -0.3);
