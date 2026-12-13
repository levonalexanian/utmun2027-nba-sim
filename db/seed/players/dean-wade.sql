-- https://www.nba.com/stats/player/1629731
-- https://www.basketball-reference.com/players/w/wadede01.html
-- https://www.salaryswish.com/players/dean-wade

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dean-wade', 1629731, 'Dean Wade', 'PF', NULL,
    81, 228, '1996-11-20', 'USA', 'Kansas State', 'Kansas State',
    NULL, NULL, 7, '32', 6623456
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 51, 28, 980, 269, 150, 31, 119, 52, 29, 7, 16, 88,
        99, 217, 51, 142, 20, 30, 0.584, 0.574, 0.111, 10.1, 2.3, -0.6, 0.4),
    ('CLE', 2022, 44, 13, 891, 206, 150, 20, 130, 37, 28, 21, 17, 89,
        73, 177, 45, 127, 15, 23, 0.550, 0.540, 0.102, 8.5, 1.8, -0.7, 0.3),
    ('CLE', 2023, 54, 32, 1108, 291, 218, 37, 181, 43, 40, 25, 20, 93,
        96, 232, 79, 202, 20, 26, 0.598, 0.584, 0.105, 10.2, 2.5, 0.1, 0.6),
    ('CLE', 2024, 59, 30, 1252, 320, 249, 51, 198, 76, 42, 20, 22, 101,
        112, 271, 80, 222, 16, 30, 0.563, 0.561, 0.104, 10.1, 3, 0.3, 0.7),
    ('CLE', 2025, 59, 38, 1318, 342, 247, 53, 194, 88, 44, 23, 16, 90,
        122, 278, 71, 196, 27, 38, 0.580, 0.567, 0.099, 10.9, 3.1, 0.2, 0.7);
