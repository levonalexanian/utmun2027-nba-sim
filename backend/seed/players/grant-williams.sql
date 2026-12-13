-- https://www.nba.com/stats/player/1629684?PerMode=Totals
-- https://www.basketball-reference.com/players/w/willigr01.html
-- https://www.salaryswish.com/players/grant-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'grant-williams', 1629684, 'Grant Williams', 'PF', NULL,
    79, 236, '1998-11-30', 'USA', 'Tennessee', 'Tennessee',
    2019, 22, 7, '2', 13645500
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 77, 21, 1875, 602, 274, 64, 210, 78, 38, 57, 62, 186,
        205, 432, 106, 258, 86, 95, 0.635, 0.597, 0.126, 11.2, 5.1, -0.4, 0.8),
    ('BOS', 2022, 79, 23, 2045, 641, 363, 87, 276, 131, 41, 31, 82, 192,
        216, 476, 115, 291, 94, 122, 0.605, 0.575, 0.131, 10.3, 4.4, -1.1, 0.5),
    ('TOT', 2023, 76, 43, 2130, 784, 318, 86, 232, 174, 44, 39, 109, 226,
        276, 605, 126, 336, 106, 140, 0.588, 0.560, 0.159, 10.6, 2.6, -2.6, -0.3),
    ('DAL', 2023, 47, 33, 1242, 382, 169, 46, 123, 81, 24, 27, 53, 137,
        131, 317, 79, 210, 41, 55, 0.560, 0.538, 0.136, 8.3, 1.3, -3.4, -0.4),
    ('CHA', 2023, 29, 10, 888, 402, 149, 40, 109, 93, 20, 12, 56, 89,
        145, 288, 47, 126, 65, 85, 0.618, 0.585, 0.190, 13.9, 1.3, -1.5, 0.1),
    ('CHA', 2024, 16, 7, 479, 166, 82, 18, 64, 37, 18, 13, 28, 46,
        54, 123, 27, 74, 31, 37, 0.596, 0.549, 0.148, 11.5, 0.7, -1.6, 0.1),
    ('CHA', 2025, 36, 3, 711, 252, 142, 46, 96, 56, 17, 18, 31, 56,
        78, 183, 52, 134, 44, 54, 0.609, 0.568, 0.141, 12.9, 1.9, 1.6, 0.7);
