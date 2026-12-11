-- https://www.nba.com/stats/player/1628971
-- https://www.basketball-reference.com/players/b/brownbr01.html
-- https://www.salaryswish.com/players/bruce-brown-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bruce-brown', 1628971, 'Bruce Brown', 'SG', NULL,
    76, 202, '1996-08-15', 'USA', 'Miami', 'Miami',
    2018, 42, 8, '11', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 72, 45, 1774, 647, 345, 100, 245, 148, 77, 52, 56, 176,
        256, 506, 38, 94, 97, 128, 0.575, 0.543, 0.150, 15.0, 4.8, 0.7, 1.2),
    ('DEN', 2022, 80, 31, 2279, 923, 328, 63, 265, 268, 87, 51, 123, 190,
        358, 741, 91, 254, 116, 153, 0.571, 0.545, 0.178, 13.3, 4.3, -0.5, 0.9),
    ('TOT', 2023, 67, 44, 1865, 726, 284, 53, 231, 192, 59, 17, 86, 148,
        278, 582, 53, 164, 117, 142, 0.563, 0.523, 0.165, 11.6, 2.2, -3.3, -0.6),
    ('IND', 2023, 33, 33, 981, 398, 154, 25, 129, 100, 35, 8, 41, 81,
        149, 314, 33, 101, 67, 82, 0.568, 0.527, 0.167, 12.2, 1.5, -2.3, -0.1),
    ('TOR', 2023, 34, 11, 885, 328, 130, 28, 102, 92, 24, 9, 45, 67,
        129, 268, 20, 63, 50, 60, 0.557, 0.519, 0.164, 10.9, 0.7, -4.5, -0.5),
    ('TOT', 2024, 41, 12, 922, 340, 164, 40, 124, 84, 34, 10, 39, 71,
        130, 309, 27, 81, 53, 65, 0.504, 0.464, 0.172, 10.9, 0.7, -3.8, -0.4),
    ('TOR', 2024, 18, 0, 353, 151, 68, 17, 51, 28, 17, 3, 19, 26,
        57, 131, 11, 36, 26, 29, 0.525, 0.477, 0.193, 12.3, 0.4, -2.5, 0.0),
    ('NOP', 2024, 23, 12, 569, 189, 96, 23, 73, 56, 17, 7, 20, 45,
        73, 178, 16, 45, 27, 36, 0.488, 0.455, 0.159, 10.1, 0.2, -4.6, -0.4),
    ('DEN', 2025, 82, 4, 1998, 649, 318, 85, 233, 174, 85, 20, 91, 195,
        248, 522, 57, 148, 96, 126, 0.562, 0.530, 0.145, 10.8, 2.9, -2.4, -0.2);
