-- https://www.nba.com/stats/player/203114
-- https://www.basketball-reference.com/players/m/middlkh01.html
-- https://www.salaryswish.com/players/khris-middleton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'khris-middleton', 203114, 'Khris Middleton', 'SF', NULL,
    79, 222, '1991-08-12', 'USA', 'Texas A&M', 'Texas A&M',
    2012, 39, 14, '20', 33296296
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 66, 66, 2141, 1325, 356, 41, 315, 358, 76, 18, 190, 160,
        452, 1021, 162, 434, 259, 291, 0.577, 0.522, 0.267, 18.1, 5.3, 1.6, 1.9),
    ('MIL', 2022, 33, 19, 801, 497, 140, 28, 112, 163, 23, 5, 71, 68,
        177, 406, 51, 162, 92, 102, 0.551, 0.499, 0.274, 17.4, 1.9, 0.8, 0.6),
    ('MIL', 2023, 55, 55, 1487, 828, 257, 40, 217, 292, 51, 15, 127, 141,
        317, 643, 94, 247, 100, 120, 0.595, 0.566, 0.239, 17, 3.4, 1.1, 1.2),
    ('TOT', 2024, 37, 21, 843, 440, 137, 13, 124, 150, 35, 8, 56, 75,
        160, 337, 48, 133, 72, 84, 0.588, 0.546, 0.220, 16.7, 2, 0.7, 0.6),
    ('MIL', 2024, 23, 7, 534, 290, 85, 5, 80, 102, 17, 5, 37, 52,
        108, 211, 35, 86, 39, 46, 0.627, 0.595, 0.220, 17.8, 1.7, 2.2, 0.6),
    ('WAS', 2024, 14, 14, 309, 150, 52, 8, 44, 48, 18, 3, 19, 23,
        52, 126, 13, 47, 33, 38, 0.526, 0.464, 0.220, 14.9, 0.4, -2, 0),
    ('TOT', 2025, 63, 50, 1439, 640, 231, 51, 180, 176, 41, 9, 108, 144,
        227, 540, 67, 186, 119, 136, 0.533, 0.482, 0.206, 10.9, 0.3, -4.4, -0.9),
    ('DAL', 2025, 29, 16, 612, 289, 97, 21, 76, 65, 15, 0, 51, 58,
        97, 240, 34, 87, 61, 67, 0.536, 0.475, 0.219, 10.2, 0.1, -4.9, -0.4),
    ('WAS', 2025, 34, 34, 827, 351, 134, 30, 104, 111, 26, 9, 57, 86,
        130, 300, 33, 99, 58, 69, 0.531, 0.488, 0.196, 11.5, 0.2, -4, -0.4);
