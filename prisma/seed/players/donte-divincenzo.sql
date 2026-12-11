-- https://www.nba.com/stats/player/1628978
-- https://www.basketball-reference.com/players/d/divindo01.html
-- https://www.salaryswish.com/players/donte-divincenzo

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'donte-divincenzo', 1628978, 'Donte DiVincenzo', 'SG', NULL,
    76, 203, '1997-01-31', 'USA', 'Villanova', 'Villanova',
    2018, 17, 8, '0', 11990000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 42, 1, 1006, 380, 170, 40, 130, 118, 48, 8, 72, 69,
        118, 336, 74, 218, 70, 83, 0.510, 0.461, 0.189, 11.3, 0.7, -2.3, -0.1),
    ('MIL', 2021, 17, 0, 341, 122, 60, 18, 42, 29, 11, 3, 28, 26,
        39, 118, 21, 74, 23, 27, 0.470, 0.419, 0.198, 7.9, -0.1, -5.5, -0.3),
    ('SAC', 2021, 25, 1, 665, 258, 110, 22, 88, 89, 37, 5, 44, 43,
        79, 218, 53, 144, 47, 56, 0.532, 0.484, 0.185, 13, 0.8, -0.6, 0.2),
    ('GSW', 2022, 72, 36, 1894, 678, 325, 80, 245, 252, 97, 10, 112, 133,
        235, 540, 150, 378, 58, 71, 0.593, 0.574, 0.151, 12.8, 4.2, 0.7, 1.3),
    ('NYK', 2023, 81, 63, 2360, 1259, 297, 63, 234, 216, 107, 36, 113, 166,
        445, 1004, 283, 705, 86, 114, 0.597, 0.584, 0.213, 16, 6.6, 3.4, 3.2),
    ('MIN', 2024, 62, 10, 1606, 723, 228, 32, 196, 225, 73, 17, 99, 114,
        250, 593, 174, 438, 49, 63, 0.582, 0.568, 0.194, 14.1, 3.9, 1.9, 1.6),
    ('MIN', 2025, 82, 82, 2494, 1000, 336, 67, 269, 313, 104, 34, 118, 197,
        339, 835, 244, 644, 78, 105, 0.567, 0.552, 0.169, 12.5, 5.2, 0.8, 1.7);
