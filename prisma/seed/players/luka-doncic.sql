-- https://www.nba.com/stats/player/1629029
-- https://www.basketball-reference.com/players/d/doncilu01.html
-- https://www.salaryswish.com/players/luka-doncic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'luka-doncic', 1629029, 'Luka Dončić', 'PG', 'SG',
    80, 230, '1999-02-28', 'Slovenia', 'Real Madrid',
    2018, 3, 8, '77', 45999660
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 65, 65, 2301, 1847, 593, 56, 537, 568, 75, 36, 292, 145,
        641, 1403, 201, 569, 364, 489, 0.571, 0.529, 0.374, 25.1, 7.6, 8.2, 5.9),
    ('DAL', 2022, 66, 66, 2391, 2138, 569, 54, 515, 529, 90, 33, 236, 166,
        719, 1449, 185, 541, 515, 694, 0.609, 0.560, 0.376, 28.7, 10.2, 8.9, 6.6),
    ('DAL', 2023, 70, 70, 2624, 2370, 647, 59, 588, 686, 99, 38, 282, 149,
        804, 1652, 284, 744, 478, 608, 0.617, 0.573, 0.360, 28.1, 12, 9.9, 8),
    ('TOT', 2024, 50, 50, 1769, 1408, 409, 40, 369, 383, 89, 21, 179, 126,
        461, 1025, 177, 481, 309, 395, 0.587, 0.536, 0.339, 24.1, 5.9, 6.7, 3.9),
    ('DAL', 2024, 22, 22, 785, 619, 183, 16, 167, 172, 44, 9, 75, 58,
        216, 466, 75, 212, 112, 146, 0.584, 0.544, 0.331, 24.2, 2.5, 6.9, 1.8),
    ('LAL', 2024, 28, 28, 984, 789, 226, 24, 202, 211, 45, 12, 104, 68,
        245, 559, 102, 269, 197, 249, 0.590, 0.530, 0.345, 23.9, 3.4, 6.5, 2.1),
    ('LAL', 2025, 64, 64, 2289, 2143, 495, 41, 454, 530, 105, 34, 255, 153,
        693, 1457, 254, 694, 503, 645, 0.616, 0.563, 0.381, 27.9, 9.5, 9.3, 6.6);
