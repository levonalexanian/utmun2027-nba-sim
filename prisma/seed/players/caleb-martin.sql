-- https://www.nba.com/stats/player/1628997
-- https://www.basketball-reference.com/players/m/martica02.html
-- https://www.salaryswish.com/players/caleb-martin
-- https://www.nba.com/hornets/hornets-waive-caleb-martin

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'caleb-martin', 1628997, 'Caleb Martin', 'SF', NULL,
    77, 205, '1995-09-28', 'USA', 'Nevada', 'Nevada',
    2019, NULL, 7, '16', 8556451
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 60, 12, 1372, 551, 230, 70, 160, 64, 58, 30, 52, 104,
        208, 410, 64, 155, 71, 93, 0.611, 0.585, 0.163, 14.8, 4, 1.1, 1.1),
    ('MIA', 2022, 71, 49, 2078, 683, 344, 88, 256, 117, 71, 31, 78, 145,
        254, 548, 84, 236, 91, 113, 0.571, 0.540, 0.144, 11.4, 3.7, -1.2, 0.4),
    ('MIA', 2023, 64, 23, 1757, 640, 281, 74, 207, 143, 47, 29, 77, 126,
        241, 559, 81, 232, 77, 99, 0.531, 0.504, 0.173, 10.8, 2.4, -2, 0),
    ('TOT', 2024, 45, 24, 1218, 356, 177, 53, 124, 95, 46, 23, 56, 87,
        129, 304, 37, 103, 61, 98, 0.513, 0.485, 0.144, 9.6, 0.6, -3.2, -0.4),
    ('DAL', 2024, 14, 0, 275, 75, 41, 10, 31, 26, 12, 3, 13, 24,
        28, 72, 4, 16, 15, 24, 0.454, 0.417, 0.149, 8, 0, -5.3, -0.2),
    ('PHI', 2024, 31, 24, 943, 281, 136, 43, 93, 69, 34, 20, 43, 63,
        101, 232, 33, 87, 46, 74, 0.531, 0.506, 0.142, 10.1, 0.6, -2.5, -0.1),
    ('DAL', 2025, 58, 12, 856, 227, 143, 28, 115, 81, 40, 15, 40, 86,
        85, 189, 20, 57, 37, 61, 0.526, 0.503, 0.125, 9.3, 0.9, -2.2, 0);
