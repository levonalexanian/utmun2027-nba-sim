-- https://www.nba.com/stats/player/1628379
-- https://www.basketball-reference.com/players/k/kennalu01.html
-- https://www.salaryswish.com/players/luke-kennard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'luke-kennard', 1628379, 'Luke Kennard', 'SG', NULL,
    77, 206, '1996-06-24', 'USA', 'Duke', 'Duke',
    2017, 12, 9, '10', 11000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 70, 13, 1919, 833, 229, 20, 209, 146, 42, 6, 60, 101,
        287, 639, 190, 423, 69, 77, 0.619, 0.598, 0.168, 13.3, 4.5, 0.5, 1.2),
    ('TOT', 2022, 59, 14, 1315, 546, 158, 15, 143, 91, 32, 5, 46, 82,
        188, 382, 133, 269, 37, 39, 0.684, 0.666, 0.145, 13, 3.4, 0.5, 0.8),
    ('LAC', 2022, 35, 11, 725, 274, 83, 6, 77, 37, 19, 4, 30, 47,
        98, 211, 59, 132, 19, 20, 0.623, 0.604, 0.150, 10.5, 1.1, -1.4, 0.1),
    ('MEM', 2022, 24, 3, 590, 272, 75, 9, 66, 54, 13, 1, 16, 35,
        90, 171, 74, 137, 18, 19, 0.758, 0.743, 0.137, 16, 2.3, 2.9, 0.7),
    ('MEM', 2023, 39, 22, 999, 429, 113, 11, 102, 136, 20, 2, 54, 39,
        141, 315, 107, 238, 40, 45, 0.641, 0.617, 0.167, 13.1, 2.1, -0.3, 0.4),
    ('MEM', 2024, 65, 11, 1472, 576, 183, 37, 146, 215, 50, 5, 72, 59,
        206, 431, 113, 261, 51, 57, 0.631, 0.609, 0.145, 13.6, 3.9, 1.1, 1.2),
    ('TOT', 2025, 78, 6, 1681, 652, 182, 32, 150, 174, 55, 8, 60, 101,
        236, 443, 117, 245, 63, 69, 0.689, 0.665, 0.135, 13.5, 4.5, 0.1, 0.9),
    ('ATL', 2025, 46, 0, 944, 364, 99, 19, 80, 96, 33, 5, 32, 53,
        129, 240, 74, 149, 32, 35, 0.713, 0.692, 0.127, 13.5, 2.7, 0.5, 0.6),
    ('LAL', 2025, 32, 6, 737, 288, 83, 13, 70, 78, 22, 3, 28, 48,
        107, 203, 43, 96, 31, 34, 0.661, 0.633, 0.146, 13.4, 1.8, -0.4, 0.3);
