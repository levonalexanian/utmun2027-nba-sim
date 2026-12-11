-- https://www.basketball-reference.com/players/g/grimequ01.html
-- https://www.nba.com/stats/player/1629656
-- https://www.salaryswish.com/players/quentin-grimes

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'quentin-grimes', 1629656, 'Quentin Grimes', 'SG', NULL,
    77, 207, '2000-05-08', 'USA', 'Houston', 'Houston',
    2021, 25, 5, '5', 8741209
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 46, 6, 786, 275, 94, 24, 70, 44, 31, 11, 28, 72,
        95, 235, 72, 189, 13, 19, 0.565, 0.557, 0.151, 10.7, 1.4, -0.3, 0.3),
    ('NYK', 2022, 71, 66, 2121, 799, 229, 49, 180, 150, 47, 26, 69, 177,
        282, 602, 157, 407, 78, 98, 0.619, 0.599, 0.144, 11.7, 4.8, -0.1, 1.0),
    ('TOT', 2023, 51, 18, 1025, 359, 100, 15, 85, 66, 35, 7, 28, 75,
        122, 328, 81, 240, 34, 45, 0.516, 0.495, 0.158, 8.9, 1.3, -2.2, -0.1),
    ('NYK', 2023, 45, 18, 910, 327, 88, 14, 74, 52, 30, 3, 21, 66,
        113, 286, 77, 212, 24, 34, 0.543, 0.530, 0.153, 9.5, 1.5, -1.5, 0.1),
    ('DET', 2023, 6, 0, 115, 32, 12, 1, 11, 14, 5, 4, 7, 9,
        9, 42, 4, 28, 10, 11, 0.342, 0.262, 0.200, 3.9, -0.3, -8.1, -0.2),
    ('TOT', 2024, 75, 37, 2013, 1092, 324, 59, 265, 228, 74, 22, 141, 138,
        384, 823, 162, 421, 162, 214, 0.595, 0.565, 0.228, 15.9, 3.4, 0.4, 1.2),
    ('DAL', 2024, 47, 12, 1070, 480, 179, 30, 149, 101, 32, 10, 61, 78,
        169, 365, 80, 201, 62, 81, 0.599, 0.573, 0.185, 13.3, 1.7, -0.3, 0.5),
    ('PHI', 2024, 28, 25, 943, 612, 145, 29, 116, 127, 42, 12, 80, 60,
        215, 458, 82, 220, 100, 133, 0.592, 0.559, 0.275, 18.8, 1.6, 1.2, 0.8),
    ('PHI', 2025, 75, 19, 2206, 1006, 273, 46, 227, 244, 64, 28, 133, 155,
        340, 755, 127, 380, 199, 237, 0.585, 0.534, 0.190, 12.9, 3.6, -1.6, 0.2);
