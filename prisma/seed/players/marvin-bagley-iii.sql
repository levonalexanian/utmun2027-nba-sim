-- https://www.nba.com/stats/player/1628963
-- https://www.basketball-reference.com/players/b/baglema01.html
-- https://www.salaryswish.com/players/marvin-bagleyiii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'marvin-bagley-iii', 1628963, 'Marvin Bagley III', 'PF', 'C',
    82, 235, '1999-03-14', 'USA', 'Duke', 'Duke',
    2018, 2, 8, '35', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 48, 25, 1146, 540, 338, 105, 233, 36, 22, 18, 39, 93,
        225, 446, 23, 97, 67, 101, 0.551, 0.530, 0.198, 15.7, 2, -2.3, -0.1),
    ('DET', 2021, 18, 8, 490, 262, 123, 38, 85, 19, 13, 7, 18, 43,
        111, 200, 8, 35, 32, 54, 0.585, 0.575, 0.212, 17.7, 1.1, -0.6, 0.2),
    ('SAC', 2021, 30, 17, 656, 278, 215, 67, 148, 17, 9, 11, 21, 50,
        114, 246, 15, 62, 35, 47, 0.521, 0.494, 0.188, 14.3, 0.9, -3.5, -0.3),
    ('DET', 2022, 42, 25, 990, 504, 269, 94, 175, 36, 19, 30, 46, 81,
        202, 382, 19, 66, 81, 108, 0.587, 0.554, 0.204, 17.2, 2, -0.9, 0.3),
    ('TOT', 2023, 50, 25, 1053, 583, 312, 130, 182, 55, 20, 33, 59, 81,
        239, 408, 9, 23, 96, 126, 0.629, 0.597, 0.210, 19.4, 2.7, -0.4, 0.4),
    ('DET', 2023, 26, 10, 478, 265, 118, 46, 72, 27, 5, 14, 29, 40,
        107, 181, 1, 6, 50, 61, 0.638, 0.594, 0.211, 18.2, 1.1, -1.2, 0.1),
    ('WAS', 2023, 24, 15, 575, 318, 194, 84, 110, 28, 15, 19, 30, 41,
        132, 227, 8, 17, 46, 65, 0.622, 0.599, 0.209, 20.5, 1.6, 0.3, 0.3),
    ('TOT', 2024, 31, 2, 265, 136, 84, 38, 46, 11, 9, 8, 12, 18,
        55, 106, 3, 19, 23, 35, 0.560, 0.533, 0.209, 18.4, 0.6, -1.2, 0.1),
    ('MEM', 2024, 12, 1, 99, 43, 28, 11, 17, 4, 2, 3, 1, 6,
        17, 35, 1, 9, 8, 12, 0.534, 0.500, 0.168, 15.7, 0.3, -1.5, 0),
    ('WAS', 2024, 19, 1, 167, 93, 56, 27, 29, 7, 7, 5, 11, 12,
        38, 71, 2, 10, 15, 23, 0.573, 0.549, 0.233, 19.9, 0.3, -1, 0),
    ('TOT', 2025, 60, 12, 1201, 627, 366, 150, 216, 85, 28, 43, 61, 123,
        254, 411, 24, 52, 95, 144, 0.661, 0.647, 0.186, 20.2, 3.8, 0.8, 0.8),
    ('DAL', 2025, 22, 4, 470, 242, 150, 53, 97, 29, 8, 16, 17, 45,
        100, 165, 16, 33, 26, 47, 0.652, 0.655, 0.180, 19.7, 1.6, 1, 0.3),
    ('WAS', 2025, 38, 8, 731, 385, 216, 97, 119, 56, 20, 27, 44, 78,
        154, 246, 8, 19, 69, 97, 0.667, 0.642, 0.190, 20.5, 2.1, 0.7, 0.5);
