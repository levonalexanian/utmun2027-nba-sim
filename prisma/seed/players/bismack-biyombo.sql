-- https://www.nba.com/stats/player/202687
-- https://www.basketball-reference.com/players/b/biyombi01.html
-- https://www.salaryswish.com/players/bismack-biyombo

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bismack-biyombo', 202687, 'Bismack Biyombo', 'C', NULL,
    80, 255, '1992-08-28', 'Democratic Republic of the Congo', 'Baloncesto Fuenlabrada',
    2011, 7, 15, '18', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 36, 3, 506, 210, 167, 63, 104, 23, 12, 26, 25, 70,
        86, 145, 0, 0, 38, 71, 0.596, 0.593, 0.171, 17.3, 1.8, -1.3, 0.1),
    ('PHX', 2022, 61, 14, 874, 263, 260, 89, 171, 56, 18, 88, 51, 114,
        119, 206, 0, 0, 25, 70, 0.555, 0.578, 0.140, 14.4, 1.9, -0.9, 0.2),
    ('TOT', 2023, 40, 27, 791, 174, 209, 62, 147, 53, 11, 37, 42, 89,
        74, 131, 0, 0, 26, 54, 0.562, 0.565, 0.107, 9.9, 1.1, -3.4, -0.3),
    ('MEM', 2023, 30, 27, 718, 156, 191, 57, 134, 51, 10, 34, 38, 82,
        67, 119, 0, 0, 22, 46, 0.560, 0.563, 0.106, 10, 1, -3.2, -0.2),
    ('OKC', 2023, 10, 0, 73, 18, 18, 5, 13, 2, 1, 3, 4, 7,
        7, 12, 0, 0, 4, 8, 0.580, 0.583, 0.116, 8.9, 0.1, -5.2, -0.1),
    ('SAS', 2024, 28, 26, 527, 144, 158, 43, 115, 31, 16, 23, 27, 52,
        67, 114, 0, 0, 10, 25, 0.576, 0.588, 0.123, 12.2, 0.8, -3.6, -0.2),
    ('SAS', 2025, 25, 1, 141, 23, 26, 5, 21, 5, 4, 2, 8, 27,
        9, 15, 0, 0, 5, 7, 0.636, 0.600, 0.078, 4.5, 0.2, -5.8, -0.1);
