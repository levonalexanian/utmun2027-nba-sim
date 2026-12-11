-- https://www.nba.com/stats/player/203482
-- https://www.basketball-reference.com/players/o/olynyke01.html
-- https://www.salaryswish.com/players/kelly-olynyk

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kelly-olynyk', 203482, 'Kelly Olynyk', 'C', NULL,
    84, 240, '1991-04-19', 'Canada', 'Gonzaga', 'Gonzaga',
    2013, 13, 13, '8', 13445122
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 40, 1, 764, 365, 177, 54, 123, 111, 31, 19, 58, 100,
        128, 286, 40, 119, 69, 89, 0.561, 0.517, 0.215, 16.7, 1.6, 1.6, 0.7),
    ('UTA', 2022, 68, 68, 1942, 847, 420, 82, 338, 252, 60, 37, 168, 232,
        278, 557, 93, 236, 198, 232, 0.643, 0.583, 0.178, 14.4, 4.3, 0.4, 1.2),
    ('TOT', 2023, 78, 27, 1759, 762, 411, 108, 303, 347, 74, 30, 152, 230,
        276, 497, 60, 155, 150, 180, 0.661, 0.616, 0.175, 17.4, 4.9, 1.8, 1.7),
    ('TOR', 2023, 28, 19, 739, 356, 157, 45, 112, 128, 37, 18, 71, 98,
        131, 239, 24, 71, 70, 85, 0.644, 0.598, 0.200, 17.4, 1.7, 0.7, 0.5),
    ('UTA', 2023, 50, 8, 1019, 406, 254, 63, 191, 219, 37, 12, 81, 132,
        145, 258, 36, 84, 80, 95, 0.677, 0.632, 0.156, 17.3, 3.1, 2.6, 1.2),
    ('TOT', 2024, 44, 22, 891, 384, 206, 62, 144, 128, 33, 19, 76, 123,
        134, 268, 33, 79, 83, 108, 0.609, 0.562, 0.185, 14.9, 1.7, -0.7, 0.3),
    ('NOP', 2024, 20, 20, 508, 213, 117, 37, 80, 72, 17, 11, 41, 64,
        75, 150, 14, 36, 49, 65, 0.596, 0.547, 0.182, 14.8, 0.8, -1.4, 0.1),
    ('TOR', 2024, 24, 2, 383, 171, 89, 25, 64, 56, 16, 8, 35, 59,
        59, 118, 19, 43, 34, 43, 0.624, 0.581, 0.188, 14.9, 0.9, 0.2, 0.2),
    ('SAS', 2025, 42, 0, 360, 133, 76, 24, 52, 49, 15, 3, 24, 39,
        47, 96, 12, 47, 27, 38, 0.590, 0.552, 0.160, 13.5, 1, -0.1, 0.2);
