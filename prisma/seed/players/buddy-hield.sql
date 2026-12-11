-- https://www.nba.com/stats/player/1627741?PerMode=Totals
-- https://www.basketball-reference.com/players/h/hieldbu01.html
-- https://www.salaryswish.com/players/buddy-hield

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'buddy-hield', 1627741, 'Buddy Hield', 'SG', NULL,
    76, 220, '1992-12-17', 'Bahamas', 'Oklahoma', 'Oklahoma',
    2016, 6, 10, '8', 9219512
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 81, 32, 2499, 1265, 353, 66, 287, 229, 73, 25, 153, 184,
        446, 1098, 262, 716, 111, 127, 0.548, 0.526, 0.224, 12.9, 1.9, -1.2, 0.5),
    ('SAC', 2021, 55, 6, 1574, 792, 221, 43, 178, 105, 48, 15, 90, 113,
        265, 693, 182, 495, 80, 92, 0.540, 0.514, 0.225, 11.9, 0.7, -1.3, 0.3),
    ('IND', 2021, 26, 26, 925, 473, 132, 23, 109, 124, 25, 10, 63, 71,
        181, 405, 80, 221, 31, 35, 0.563, 0.546, 0.224, 14.5, 1.1, -1.1, 0.2),
    ('IND', 2022, 80, 73, 2482, 1344, 400, 67, 333, 225, 92, 26, 139, 156,
        475, 1038, 288, 677, 106, 129, 0.614, 0.596, 0.208, 15.4, 4.4, 1.9, 2.4),
    ('TOT', 2023, 84, 42, 2160, 1013, 269, 61, 208, 236, 70, 42, 103, 169,
        371, 850, 219, 568, 52, 59, 0.578, 0.565, 0.192, 13.3, 3.5, 0.4, 1.3),
    ('IND', 2023, 52, 28, 1336, 623, 167, 34, 133, 139, 43, 31, 62, 103,
        229, 517, 137, 357, 28, 33, 0.586, 0.575, 0.186, 13.1, 2.0, 0.2, 0.7),
    ('PHI', 2023, 32, 14, 824, 390, 102, 27, 75, 97, 27, 11, 41, 66,
        142, 333, 82, 211, 24, 26, 0.566, 0.550, 0.202, 13.6, 1.5, 0.8, 0.6),
    ('GSW', 2024, 82, 22, 1863, 912, 264, 51, 213, 134, 69, 23, 91, 132,
        328, 786, 203, 549, 53, 64, 0.560, 0.546, 0.205, 12.3, 2.8, -1.0, 0.5),
    ('TOT', 2025, 51, 3, 819, 390, 116, 27, 89, 71, 39, 9, 48, 57,
        143, 327, 74, 212, 30, 37, 0.568, 0.550, 0.203, 12.8, 1.0, -1.0, 0.2),
    ('GSW', 2025, 44, 3, 768, 354, 108, 26, 82, 66, 37, 9, 42, 56,
        130, 300, 67, 195, 27, 34, 0.562, 0.545, 0.197, 12.6, 1.0, -1.0, 0.2),
    ('ATL', 2025, 7, 0, 51, 36, 8, 1, 7, 5, 2, 0, 6, 1,
        13, 27, 7, 17, 3, 3, 0.636, 0.611, 0.281, 16.5, 0.0, -1.1, 0.0);
