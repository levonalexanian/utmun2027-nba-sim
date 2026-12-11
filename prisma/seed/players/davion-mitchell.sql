-- https://www.nba.com/stats/player/1630558?PerMode=Totals
-- https://www.basketball-reference.com/players/m/mitchda01.html
-- https://www.salaryswish.com/players/davion-mitchell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'davion-mitchell', 1630558, 'Davion Mitchell', 'PG', NULL,
    72, 202, '1998-09-05', 'USA', 'Baylor', 'Baylor',
    2021, 9, 5, '45', 11600000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2021, 75, 19, 2076, 861, 166, 33, 133, 313, 55, 24, 114, 141,
        352, 843, 101, 320, 56, 85, 0.489, 0.477, 0.206, 10.8, 0.1, -3.8, -0.9),
    ('SAC', 2022, 80, 9, 1447, 450, 105, 16, 89, 185, 44, 15, 62, 112,
        181, 399, 63, 197, 25, 31, 0.545, 0.533, 0.141, 9.4, 1.5, -2.8, -0.3),
    ('SAC', 2023, 72, 4, 1101, 379, 95, 19, 76, 134, 17, 3, 43, 85,
        146, 323, 57, 158, 30, 42, 0.555, 0.540, 0.149, 9.3, 1.3, -3.4, -0.4),
    ('TOT', 2024, 74, 37, 2027, 588, 167, 35, 132, 363, 72, 16, 128, 185,
        223, 476, 84, 211, 58, 84, 0.573, 0.557, 0.136, 10.2, 3.0, -2.6, -0.3),
    ('TOR', 2024, 44, 22, 1080, 279, 85, 16, 69, 203, 31, 8, 78, 116,
        106, 244, 42, 117, 25, 37, 0.536, 0.520, 0.131, 7.9, 0.7, -4.3, -0.6),
    ('MIA', 2024, 30, 15, 947, 309, 82, 19, 63, 160, 41, 8, 50, 69,
        117, 232, 42, 94, 33, 47, 0.611, 0.595, 0.142, 12.9, 2.3, -0.6, 0.3),
    ('MIA', 2025, 70, 70, 2000, 654, 186, 32, 154, 453, 68, 11, 108, 181,
        261, 533, 90, 228, 42, 65, 0.582, 0.574, 0.136, 12.1, 4.3, -0.9, 0.6);
