-- https://www.basketball-reference.com/players/m/mamuksa01.html
-- https://www.nba.com/stats/player/1630572
-- https://www.salaryswish.com/players/sandro-mamukelashvili

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'sandro-mamukelashvili', 1630572, 'Sandro Mamukelashvili', 'C', 'PF',
    81, 240, '1999-05-23', 'Georgia', 'Seton Hall', 'Seton Hall',
    2021, 54, 5, '54', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 41, 3, 407, 154, 82, 35, 47, 22, 9, 9, 15, 28,
        57, 115, 22, 52, 18, 22, 0.618, 0.591, 0.146, 14.7, 1.1, -0.3, 0.2),
    ('TOT', 2022, 43, 7, 660, 263, 185, 70, 115, 62, 14, 12, 35, 52,
        97, 230, 30, 99, 39, 57, 0.516, 0.487, 0.182, 13.4, 0.9, -2.4, -0.1),
    ('MIL', 2022, 24, 0, 217, 57, 56, 18, 38, 16, 4, 5, 9, 19,
        19, 58, 7, 32, 12, 18, 0.432, 0.388, 0.145, 8.5, 0.2, -3.6, -0.1),
    ('SAS', 2022, 19, 7, 443, 206, 129, 52, 77, 46, 10, 7, 26, 33,
        78, 172, 23, 67, 27, 39, 0.545, 0.520, 0.201, 15.9, 0.6, -1.8, 0.0),
    ('SAS', 2023, 46, 5, 451, 190, 147, 45, 102, 49, 7, 12, 19, 35,
        73, 155, 19, 64, 25, 34, 0.559, 0.532, 0.177, 15.8, 1.0, -0.5, 0.2),
    ('SAS', 2024, 61, 0, 681, 385, 187, 62, 125, 48, 22, 17, 26, 60,
        141, 281, 60, 161, 43, 58, 0.628, 0.609, 0.208, 19.7, 2.2, 2.3, 0.7),
    ('TOR', 2025, 80, 13, 1751, 893, 395, 108, 287, 151, 64, 41, 67, 147,
        330, 631, 115, 296, 118, 158, 0.637, 0.614, 0.188, 18.1, 6.2, 2.8, 2.1);
