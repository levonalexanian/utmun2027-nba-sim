-- https://www.nba.com/stats/player/1627734
-- https://www.basketball-reference.com/players/s/sabondo01.html
-- https://www.salaryswish.com/players/domantas-sabonis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'domantas-sabonis', 1627734, 'Domantas Sabonis', 'C', 'PF',
    82, 240, '1996-05-03', 'Lithuania', 'Gonzaga', 'Gonzaga',
    2016, 11, 10, '11', 42336000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 62, 61, 2136, 1171, 752, 201, 551, 323, 59, 27, 195, 203,
        443, 773, 39, 125, 246, 332, 0.637, 0.598, 0.223, 21.9, 7.1, 4.1, 3.2),
    ('IND', 2021, 47, 46, 1632, 888, 567, 155, 412, 236, 46, 22, 143, 146,
        331, 571, 35, 108, 191, 258, 0.649, 0.610, 0.217, 22.2, 5.7, 4.6, 2.7),
    ('SAC', 2021, 15, 15, 504, 283, 185, 46, 139, 87, 13, 5, 52, 57,
        112, 202, 4, 17, 55, 74, 0.603, 0.564, 0.244, 21, 1.4, 2.3, 0.5),
    ('SAC', 2022, 79, 79, 2736, 1510, 973, 251, 722, 573, 65, 39, 230, 279,
        577, 938, 31, 83, 325, 438, 0.668, 0.632, 0.213, 23.5, 12.6, 5.8, 5.4),
    ('SAC', 2023, 82, 82, 2928, 1593, 1120, 294, 826, 673, 74, 48, 272, 250,
        634, 1068, 33, 87, 292, 415, 0.637, 0.609, 0.222, 23.2, 12.6, 6.5, 6.2),
    ('SAC', 2024, 70, 70, 2429, 1337, 972, 267, 705, 423, 48, 26, 202, 229,
        527, 893, 65, 156, 218, 289, 0.655, 0.627, 0.216, 22.9, 10.1, 5.2, 4.4),
    ('SAC', 2025, 19, 15, 564, 301, 216, 64, 152, 78, 18, 4, 51, 66,
        120, 221, 5, 27, 56, 77, 0.590, 0.554, 0.230, 19.2, 1.1, 0.6, 0.4);
