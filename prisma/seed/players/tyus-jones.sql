-- https://www.nba.com/stats/player/1626145
-- https://www.basketball-reference.com/players/j/jonesty01.html
-- https://www.salaryswish.com/players/tyus-jones

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyus-jones', 1626145, 'Tyus Jones', 'PG', NULL,
    72, 196, '1996-05-10', 'USA', 'Duke', 'Duke',
    2015, 24, 11, '5', 7814552
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 73, 23, 1549, 632, 176, 17, 159, 324, 66, 2, 46, 32,
        249, 552, 80, 205, 54, 66, 0.544, 0.524, 0.166, 16.5, 5.1, 1.7, 1.4),
    ('MEM', 2022, 80, 22, 1939, 823, 200, 28, 172, 417, 83, 6, 74, 32,
        311, 710, 121, 326, 80, 100, 0.546, 0.523, 0.177, 16.0, 5.7, 1.6, 1.7),
    ('WAS', 2023, 66, 66, 1933, 790, 179, 20, 159, 485, 71, 18, 66, 48,
        326, 666, 106, 256, 32, 40, 0.578, 0.569, 0.163, 16.5, 4.5, 0.7, 1.3),
    ('PHX', 2024, 81, 58, 2174, 829, 196, 40, 156, 429, 69, 8, 91, 63,
        306, 683, 166, 401, 51, 57, 0.585, 0.570, 0.162, 14.5, 4.4, 0.1, 1.1),
    ('TOT', 2025, 67, 12, 979, 199, 76, 12, 64, 159, 37, 3, 25, 31,
        76, 218, 40, 137, 7, 9, 0.448, 0.440, 0.107, 8.3, 1.0, -2.4, -0.1),
    ('ORL', 2025, 48, 8, 754, 144, 53, 9, 44, 116, 33, 3, 14, 25,
        54, 158, 30, 102, 6, 6, 0.448, 0.437, 0.098, 8.4, 1.0, -1.7, 0.1),
    ('DAL', 2025, 8, 2, 133, 31, 9, 1, 8, 30, 3, 0, 5, 5,
        13, 34, 4, 19, 1, 2, 0.444, 0.441, 0.125, 8.7, 0.1, -4.3, -0.1),
    ('DEN', 2025, 11, 2, 92, 24, 14, 2, 12, 13, 1, 0, 6, 1,
        9, 26, 6, 16, 0, 1, 0.454, 0.462, 0.153, 6.5, -0.1, -5.7, -0.1);
