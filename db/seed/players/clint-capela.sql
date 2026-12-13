-- https://www.nba.com/stats/player/203991
-- https://www.basketball-reference.com/players/c/capelca01.html
-- https://www.salaryswish.com/players/clint-capela

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'clint-capela', 203991, 'Clint Capela', 'C', NULL,
    82, 256, '1994-05-18', 'Switzerland', 'Élan Chalon',
    2014, 25, 12, '30', 6700000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 74, 73, 2042, 820, 877, 279, 598, 92, 55, 93, 44, 166,
        370, 604, 0, 1, 80, 169, 0.604, 0.613, 0.155, 21.4, 8.3, 2, 2.1),
    ('ATL', 2022, 65, 63, 1730, 779, 717, 258, 459, 58, 45, 79, 54, 139,
        350, 536, 0, 1, 79, 131, 0.656, 0.653, 0.157, 22.1, 7.2, 2.2, 1.8),
    ('ATL', 2023, 73, 73, 1883, 836, 776, 335, 441, 91, 43, 106, 74, 164,
        353, 618, 0, 1, 130, 206, 0.590, 0.571, 0.173, 20.7, 6.3, 0.1, 1),
    ('ATL', 2024, 55, 41, 1176, 488, 469, 174, 295, 62, 34, 53, 47, 106,
        218, 390, 0, 1, 52, 97, 0.564, 0.559, 0.167, 17.7, 3.2, -1, 0.3),
    ('HOU', 2025, 75, 3, 926, 282, 345, 160, 185, 50, 36, 63, 41, 74,
        118, 227, 1, 2, 45, 78, 0.540, 0.522, 0.137, 17.9, 3, 0.4, 0.6);
