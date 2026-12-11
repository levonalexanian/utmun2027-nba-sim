-- https://www.nba.com/stats/player/1627827
-- https://www.basketball-reference.com/players/f/finnedo01.html
-- https://www.salaryswish.com/players/dorian-finneysmith
-- https://www.nba.com/mavs/mavericks-sign-forward-dorian-finney-smith

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dorian-finney-smith', 1627827, 'Dorian Finney-Smith', 'PF', NULL,
    79, 220, '1993-05-04', 'USA', 'Florida', 'Florida',
    2016, NULL, 10, '2', 12700000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 80, 80, 2644, 880, 375, 122, 253, 150, 88, 39, 80, 183,
        326, 692, 172, 435, 56, 83, 0.604, 0.595, 0.138, 12.5, 6.6, 0.8, 1.9),
    ('TOT', 2022, 66, 66, 2009, 551, 316, 114, 202, 100, 55, 36, 62, 144,
        196, 501, 114, 338, 45, 59, 0.523, 0.505, 0.132, 9.2, 2.1, -2, 0),
    ('BKN', 2022, 26, 26, 721, 186, 128, 47, 81, 41, 17, 16, 26, 64,
        67, 191, 37, 121, 15, 19, 0.466, 0.448, 0.139, 7.7, 0.4, -3.7, -0.3),
    ('DAL', 2022, 40, 40, 1288, 365, 188, 67, 121, 59, 38, 20, 36, 80,
        129, 310, 77, 217, 30, 40, 0.557, 0.540, 0.128, 10, 1.7, -1.1, 0.3),
    ('BKN', 2023, 68, 56, 1935, 580, 317, 109, 208, 107, 56, 38, 59, 150,
        215, 511, 117, 336, 33, 46, 0.546, 0.535, 0.132, 10.1, 2.6, -2, 0),
    ('TOT', 2024, 63, 40, 1819, 549, 247, 80, 167, 90, 58, 23, 56, 136,
        195, 435, 129, 314, 30, 45, 0.604, 0.597, 0.123, 10.1, 2.9, -1, 0.5),
    ('BKN', 2024, 20, 20, 579, 208, 91, 31, 60, 31, 18, 12, 18, 54,
        73, 159, 47, 108, 15, 24, 0.613, 0.607, 0.142, 12.2, 1.1, 0, 0.3),
    ('LAL', 2024, 43, 20, 1239, 341, 156, 49, 107, 59, 40, 11, 38, 82,
        122, 276, 82, 206, 15, 21, 0.598, 0.591, 0.115, 9.2, 1.8, -1.5, 0.2),
    ('HOU', 2025, 37, 1, 620, 123, 93, 35, 58, 36, 16, 6, 22, 61,
        44, 132, 27, 100, 8, 9, 0.452, 0.436, 0.107, 5.8, 0.5, -4.3, -0.4);
