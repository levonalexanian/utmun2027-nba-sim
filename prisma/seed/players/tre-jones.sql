-- https://www.nba.com/stats/player/1630200
-- https://www.basketball-reference.com/players/j/jonestr01.html
-- https://www.salaryswish.com/players/tre-jones

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tre-jones', 1630200, 'Tre Jones', 'PG', NULL,
    73, 190, '2000-01-08', 'USA', 'Duke', 'Duke',
    2020, 41, 6, '30', 8000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 69, 11, 1148, 413, 155, 29, 126, 233, 42, 7, 46, 78,
        166, 339, 10, 51, 71, 91, 0.545, 0.504, 0.156, 15, 2.9, -0.5, 0.4),
    ('SAS', 2022, 68, 65, 1984, 875, 245, 56, 189, 448, 89, 9, 110, 98,
        341, 743, 45, 158, 148, 172, 0.534, 0.489, 0.193, 16, 3.4, -1, 0.5),
    ('SAS', 2023, 77, 48, 2138, 771, 289, 58, 231, 478, 78, 9, 116, 92,
        303, 600, 64, 191, 101, 118, 0.591, 0.558, 0.152, 14.7, 4.9, -0.4, 0.9),
    ('TOT', 2024, 46, 9, 905, 330, 116, 31, 85, 192, 37, 10, 35, 55,
        128, 238, 19, 48, 55, 67, 0.617, 0.578, 0.141, 16.3, 2.9, 1.5, 0.8),
    ('SAS', 2024, 28, 0, 450, 123, 58, 15, 43, 104, 18, 5, 21, 33,
        45, 93, 8, 26, 25, 33, 0.572, 0.527, 0.122, 13.8, 1.1, -0.1, 0.2),
    ('CHI', 2024, 18, 9, 455, 207, 58, 16, 42, 88, 19, 5, 14, 22,
        83, 145, 11, 22, 30, 34, 0.647, 0.610, 0.160, 18.8, 1.8, 3.1, 0.6),
    ('CHI', 2025, 65, 41, 1752, 914, 204, 38, 166, 350, 76, 11, 92, 94,
        341, 617, 41, 130, 191, 227, 0.637, 0.586, 0.192, 18.7, 5.7, 1.3, 1.5);
