-- https://www.basketball-reference.com/players/m/mannte01.html
-- https://www.nba.com/stats/player/1629611
-- https://www.salaryswish.com/players/terance-mann

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'terance-mann', 1629611, 'Terance Mann', 'SG', NULL,
    78, 215, '1996-10-18', 'USA', 'Florida State', 'Florida State',
    2019, 48, 7, '14', 15500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 81, 33, 2317, 872, 425, 104, 321, 209, 55, 21, 84, 178,
        334, 690, 76, 208, 128, 164, 0.572, 0.539, 0.160, 13.4, 5.5, -0.6, 0.8),
    ('LAC', 2022, 81, 36, 1872, 713, 276, 77, 199, 184, 42, 22, 80, 149,
        272, 524, 77, 198, 92, 118, 0.619, 0.593, 0.153, 13.4, 4.3, -0.2, 0.8),
    ('LAC', 2023, 75, 71, 1873, 658, 254, 87, 167, 119, 43, 15, 48, 145,
        254, 493, 71, 204, 79, 95, 0.615, 0.587, 0.136, 12.0, 4.2, -1.5, 0.2),
    ('TOT', 2024, 67, 13, 1414, 517, 199, 68, 131, 121, 47, 15, 47, 128,
        205, 413, 60, 163, 47, 68, 0.584, 0.569, 0.147, 12.0, 3.0, -1.3, 0.2),
    ('LAC', 2024, 37, 12, 732, 223, 107, 32, 75, 59, 28, 11, 25, 68,
        87, 195, 26, 75, 23, 32, 0.533, 0.513, 0.140, 10.5, 1.4, -1.3, 0.1),
    ('ATL', 2024, 30, 1, 682, 294, 92, 36, 56, 62, 19, 4, 22, 60,
        118, 218, 34, 88, 24, 36, 0.629, 0.619, 0.154, 13.7, 1.6, -1.3, 0.1),
    ('BKN', 2025, 63, 51, 1529, 455, 200, 70, 130, 190, 41, 15, 71, 155,
        168, 368, 56, 154, 63, 80, 0.564, 0.533, 0.135, 10.2, 1.8, -3.4, -0.6);
