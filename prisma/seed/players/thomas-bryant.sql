-- https://www.nba.com/stats/player/1628418
-- https://www.basketball-reference.com/players/b/bryanth01.html
-- https://www.salaryswish.com/players/thomas-bryant

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'thomas-bryant', 1628418, 'Thomas Bryant', 'C', NULL,
    81, 248, '1997-07-31', 'USA', 'Indiana', 'Indiana',
    2017, 42, 9, '3', 3287409
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 27, 9, 439, 201, 108, 26, 82, 23, 6, 21, 19, 43,
        77, 148, 12, 42, 35, 40, 0.607, 0.561, 0.187, 16.6, 1.1, -1, 0.1),
    ('TOT', 2022, 59, 26, 1081, 579, 339, 86, 253, 31, 16, 30, 38, 102,
        230, 369, 26, 59, 93, 126, 0.682, 0.659, 0.182, 19.7, 4.1, 0.6, 0.7),
    ('LAL', 2022, 41, 25, 876, 496, 279, 67, 212, 29, 14, 23, 28, 77,
        197, 301, 22, 50, 80, 108, 0.712, 0.691, 0.182, 21.5, 3.8, 2.3, 0.9),
    ('DEN', 2022, 18, 1, 205, 83, 60, 19, 41, 2, 2, 7, 10, 25,
        33, 68, 4, 9, 13, 18, 0.547, 0.515, 0.182, 11.8, 0.3, -6.6, -0.2),
    ('MIA', 2023, 38, 4, 441, 217, 141, 40, 101, 23, 10, 16, 21, 46,
        86, 149, 4, 22, 41, 47, 0.639, 0.591, 0.193, 19, 1.6, -0.4, 0.2),
    ('TOT', 2024, 66, 8, 963, 429, 251, 83, 168, 53, 28, 41, 30, 76,
        163, 321, 48, 148, 55, 64, 0.614, 0.583, 0.171, 17.2, 3.1, 0.6, 0.6),
    ('MIA', 2024, 10, 0, 115, 41, 32, 6, 26, 4, 1, 9, 2, 9,
        12, 28, 6, 17, 11, 11, 0.624, 0.536, 0.134, 15.8, 0.4, 0, 0.1),
    ('IND', 2024, 56, 8, 848, 388, 219, 77, 142, 49, 27, 32, 28, 67,
        151, 293, 42, 131, 44, 53, 0.613, 0.587, 0.176, 17.4, 2.6, 0.7, 0.6),
    ('CLE', 2025, 60, 1, 732, 370, 205, 59, 146, 33, 18, 26, 28, 75,
        135, 267, 47, 131, 53, 66, 0.625, 0.594, 0.186, 17.2, 2.3, 0.1, 0.4);
