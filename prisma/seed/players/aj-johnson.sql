-- https://www.nba.com/stats/player/1642358
-- https://www.basketball-reference.com/players/j/johnsaj01.html
-- https://www.salaryswish.com/players/aj-johnson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aj-johnson', 1642358, 'AJ Johnson', 'SG', NULL,
    77, 160, '2004-12-01', 'USA', 'Illawarra Hawks',
    2024, 23, 2, '8', 2781432
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2024, 29, 11, 638, 220, 59, 8, 51, 76, 12, 3, 35, 50,
        82, 213, 24, 90, 32, 37, 0.480, 0.441, 0.174, 7.1, -0.4, -8.1, -1),
    ('MIL', 2024, 7, 0, 44, 20, 7, 0, 7, 7, 1, 0, 4, 0,
        8, 19, 3, 5, 1, 2, 0.503, 0.500, 0.238, 10.6, 0, -4.9, 0),
    ('WAS', 2024, 22, 11, 595, 200, 52, 8, 44, 69, 11, 3, 31, 50,
        74, 194, 21, 85, 31, 35, 0.478, 0.436, 0.170, 6.9, -0.4, -8.3, -0.9),
    ('TOT', 2025, 48, 0, 453, 160, 55, 14, 41, 47, 11, 3, 30, 30,
        57, 176, 12, 57, 34, 40, 0.413, 0.358, 0.206, 5.6, -0.9, -8.9, -0.8),
    ('DAL', 2025, 23, 0, 240, 90, 24, 6, 18, 25, 4, 3, 12, 15,
        30, 93, 5, 32, 25, 28, 0.427, 0.349, 0.205, 6.7, -0.2, -7.4, -0.3),
    ('WAS', 2025, 25, 0, 214, 70, 31, 8, 23, 22, 7, 0, 18, 15,
        27, 83, 7, 25, 9, 12, 0.396, 0.367, 0.207, 4.3, -0.6, -10.5, -0.5);
