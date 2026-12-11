-- https://www.nba.com/stats/player/1629234
-- https://www.basketball-reference.com/players/e/eubandr01.html
-- https://www.salaryswish.com/players/drew-eubanks

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'drew-eubanks', 1629234, 'Drew Eubanks', 'C', 'PF',
    82, 245, '1997-02-01', 'USA', 'Oregon State', 'Oregon State',
    NULL, NULL, 8, '19', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 71, 31, 1245, 546, 382, 130, 252, 85, 31, 40, 81, 122,
        221, 371, 5, 23, 99, 130, 0.638, 0.602, 0.175, 18, 3.4, -1.4, 0.2),
    ('POR', 2021, 22, 22, 650, 318, 186, 66, 120, 35, 18, 10, 35, 61,
        137, 212, 4, 15, 40, 51, 0.678, 0.656, 0.180, 19.9, 2, -1.5, 0.1),
    ('SAS', 2021, 49, 9, 595, 228, 196, 64, 132, 50, 13, 30, 46, 61,
        84, 159, 1, 8, 59, 79, 0.588, 0.531, 0.170, 16, 1.4, -1.2, 0.1),
    ('POR', 2022, 78, 28, 1584, 518, 418, 132, 286, 103, 40, 102, 67, 169,
        214, 334, 7, 18, 83, 125, 0.666, 0.651, 0.125, 16.2, 4.4, 0.1, 0.8),
    ('PHX', 2023, 75, 6, 1169, 379, 322, 103, 219, 63, 27, 61, 61, 115,
        152, 253, 3, 3, 72, 93, 0.645, 0.607, 0.132, 14.4, 3.1, -1.2, 0.2),
    ('TOT', 2024, 61, 4, 746, 280, 226, 60, 166, 54, 12, 39, 41, 63,
        115, 194, 3, 6, 47, 71, 0.622, 0.601, 0.151, 15.6, 1.7, -0.7, 0.3),
    ('LAC', 2024, 24, 0, 178, 65, 58, 20, 38, 9, 2, 7, 10, 17,
        27, 49, 0, 1, 11, 14, 0.589, 0.551, 0.160, 14.8, 0.5, -2.7, 0),
    ('UTA', 2024, 37, 4, 568, 215, 168, 40, 128, 45, 10, 32, 31, 46,
        88, 145, 3, 5, 36, 57, 0.632, 0.617, 0.148, 15.9, 1.2, 0, 0.3),
    ('SAC', 2025, 42, 11, 552, 219, 127, 39, 88, 19, 15, 26, 30, 57,
        93, 156, 1, 7, 32, 57, 0.605, 0.599, 0.163, 13.6, 0.6, -3.7, -0.2);
