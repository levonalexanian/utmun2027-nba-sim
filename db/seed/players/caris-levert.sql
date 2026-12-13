-- https://www.nba.com/stats/player/1627747
-- https://www.basketball-reference.com/players/l/leverca01.html
-- https://www.salaryswish.com/players/caris-levert

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'caris-levert', 1627747, 'Caris LeVert', 'SG', 'SF',
    79, 205, '1994-08-25', 'USA', 'Michigan', 'Michigan',
    2016, 20, 10, '8', 14104000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 58, 49, 1781, 986, 214, 43, 171, 248, 51, 23, 108, 131,
        379, 854, 82, 256, 146, 193, 0.525, 0.492, 0.254, 15.1, 2.2, -1.2, 0.4),
    ('IND', 2021, 39, 39, 1214, 728, 150, 30, 120, 173, 35, 18, 75, 91,
        278, 622, 61, 189, 111, 146, 0.530, 0.496, 0.268, 16.3, 1.5, -0.3, 0.5),
    ('CLE', 2021, 19, 10, 567, 258, 64, 13, 51, 75, 16, 5, 33, 40,
        101, 232, 21, 67, 35, 47, 0.511, 0.481, 0.223, 12.4, 0.7, -3.1, -0.2),
    ('CLE', 2022, 74, 30, 2237, 897, 282, 53, 229, 287, 72, 24, 116, 170,
        320, 742, 127, 324, 130, 180, 0.546, 0.517, 0.187, 12.4, 4.4, -0.2, 1),
    ('CLE', 2023, 68, 10, 1958, 952, 280, 39, 241, 346, 76, 34, 117, 121,
        345, 820, 108, 332, 154, 201, 0.524, 0.487, 0.231, 14.6, 3.6, 0.2, 1.1),
    ('TOT', 2024, 64, 3, 1596, 776, 203, 41, 162, 215, 57, 33, 76, 99,
        280, 599, 106, 284, 110, 155, 0.582, 0.556, 0.194, 15.2, 4, 0.9, 1.2),
    ('CLE', 2024, 38, 3, 904, 388, 107, 22, 85, 140, 33, 19, 51, 48,
        135, 298, 60, 148, 58, 83, 0.580, 0.554, 0.181, 14.4, 2.3, 1.2, 0.7),
    ('ATL', 2024, 26, 0, 692, 388, 96, 19, 77, 75, 24, 14, 25, 51,
        145, 301, 46, 136, 52, 72, 0.583, 0.558, 0.212, 16.2, 1.6, 0.4, 0.4),
    ('DET', 2025, 60, 0, 1154, 443, 117, 23, 94, 159, 51, 41, 82, 91,
        163, 391, 60, 180, 57, 84, 0.518, 0.494, 0.184, 10.9, 1.6, -0.4, 0.5);
