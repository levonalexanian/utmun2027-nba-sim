-- https://www.nba.com/stats/player/1629638?PerMode=Totals
-- https://www.basketball-reference.com/players/a/alexani01.html
-- https://www.salaryswish.com/players/nickeil-alexanderwalker

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nickeil-alexander-walker', 1629638, 'Nickeil Alexander-Walker', 'SG', NULL,
    77, 205, '1998-09-02', 'Canada', 'Virginia Tech', 'Virginia Tech',
    2019, 17, 7, '7', 15161800
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 65, 21, 1466, 692, 187, 37, 150, 156, 46, 23, 93, 103,
        253, 680, 105, 338, 81, 109, 0.475, 0.449, 0.241, 10.5, 0.1, -2.9, -0.3),
    ('NOP', 2021, 50, 19, 1317, 639, 164, 36, 128, 139, 41, 19, 85, 88,
        237, 632, 95, 305, 70, 97, 0.474, 0.450, 0.248, 10.5, -0.1, -3.0, -0.3),
    ('UTA', 2021, 15, 2, 149, 53, 23, 1, 22, 17, 5, 4, 8, 15,
        16, 48, 10, 33, 11, 12, 0.497, 0.438, 0.179, 10.2, 0.2, -1.7, 0.0),
    ('TOT', 2022, 59, 3, 884, 363, 101, 15, 86, 108, 32, 21, 55, 88,
        131, 295, 61, 159, 40, 60, 0.565, 0.547, 0.179, 11.6, 1.1, -0.9, 0.2),
    ('UTA', 2022, 36, 3, 528, 228, 59, 8, 51, 76, 24, 14, 45, 58,
        83, 170, 35, 87, 27, 39, 0.609, 0.591, 0.184, 13.0, 0.8, 0.5, 0.3),
    ('MIN', 2022, 23, 0, 356, 135, 42, 7, 35, 32, 8, 7, 10, 30,
        48, 125, 26, 72, 13, 21, 0.503, 0.488, 0.173, 9.6, 0.3, -3.0, -0.1),
    ('MIN', 2023, 82, 20, 1921, 655, 167, 35, 132, 204, 64, 42, 76, 143,
        236, 538, 131, 335, 52, 65, 0.578, 0.560, 0.148, 10.9, 4.3, 0.2, 1.1),
    ('MIN', 2024, 82, 10, 2073, 773, 265, 54, 211, 223, 50, 34, 99, 139,
        270, 616, 141, 370, 92, 118, 0.579, 0.553, 0.160, 11.6, 4.3, -0.4, 0.8),
    ('ATL', 2025, 78, 71, 2603, 1624, 268, 52, 216, 286, 102, 42, 162, 173,
        548, 1195, 251, 629, 277, 307, 0.610, 0.564, 0.239, 16.5, 6.3, 1.2, 2.1);
