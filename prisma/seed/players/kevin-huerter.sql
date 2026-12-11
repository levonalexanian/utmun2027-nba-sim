-- https://www.nba.com/stats/player/1628989
-- https://www.basketball-reference.com/players/h/huertke01.html
-- https://www.salaryswish.com/players/kevin-huerter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kevin-huerter', 1628989, 'Kevin Huerter', 'SG', 'SF',
    78, 190, '1998-08-27', 'USA', 'Maryland', 'Maryland',
    2018, 19, 8, '27', 17991071
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 74, 60, 2188, 892, 254, 32, 222, 203, 55, 26, 91, 185,
        345, 760, 160, 411, 42, 52, 0.570, 0.559, 0.175, 11.9, 2.8, -1.2, 0.4),
    ('SAC', 2022, 75, 75, 2203, 1140, 251, 42, 209, 221, 80, 24, 97, 181,
        420, 866, 205, 510, 95, 131, 0.617, 0.603, 0.199, 15.2, 4.9, 1, 1.7),
    ('SAC', 2023, 64, 59, 1562, 655, 224, 38, 186, 166, 45, 23, 53, 135,
        248, 560, 123, 341, 36, 47, 0.564, 0.553, 0.173, 12.4, 2.9, -0.8, 0.5),
    ('TOT', 2024, 69, 31, 1679, 681, 205, 30, 175, 156, 66, 23, 67, 121,
        257, 604, 132, 391, 35, 49, 0.544, 0.535, 0.175, 11.3, 1.9, -2, 0),
    ('SAC', 2024, 43, 15, 899, 338, 120, 19, 101, 74, 36, 16, 37, 70,
        128, 310, 62, 205, 20, 28, 0.524, 0.513, 0.172, 10.6, 0.8, -2.3, -0.1),
    ('CHI', 2024, 26, 16, 780, 343, 85, 11, 74, 82, 30, 7, 30, 51,
        129, 294, 70, 186, 15, 21, 0.566, 0.558, 0.178, 12, 1.1, -1.5, 0.1),
    ('TOT', 2025, 69, 14, 1549, 693, 240, 34, 206, 178, 63, 33, 72, 115,
        269, 596, 100, 325, 55, 71, 0.552, 0.535, 0.188, 13.2, 2.5, -0.6, 0.6),
    ('CHI', 2025, 44, 11, 1037, 479, 169, 23, 146, 116, 35, 26, 49, 85,
        184, 404, 70, 223, 41, 56, 0.559, 0.542, 0.192, 13.2, 1.3, -1, 0.3),
    ('DET', 2025, 25, 3, 512, 214, 71, 11, 60, 62, 28, 7, 23, 30,
        85, 192, 30, 102, 14, 15, 0.539, 0.521, 0.180, 13.4, 1.2, 0.3, 0.3);
