-- https://www.nba.com/stats/player/1630169
-- https://www.basketball-reference.com/players/h/halibty01.html
-- https://www.salaryswish.com/players/tyrese-haliburton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyrese-haliburton', 1630169, 'Tyrese Haliburton', 'PG', 'SG',
    77, 185, '2000-02-29', 'USA', 'Iowa State', 'Iowa State',
    2020, 12, 5, '0', 45550512
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 77, 77, 2695, 1181, 311, 61, 250, 628, 134, 49, 199, 121,
        430, 909, 161, 389, 160, 190, 0.595, 0.562, 0.190, 18.2, 7, 2.6, 3.1),
    ('SAC', 2021, 51, 51, 1757, 727, 199, 39, 160, 379, 86, 34, 115, 71,
        268, 586, 104, 252, 87, 104, 0.575, 0.546, 0.183, 17, 4, 2.6, 2),
    ('IND', 2021, 26, 26, 938, 454, 112, 22, 90, 249, 48, 15, 84, 50,
        162, 323, 57, 137, 73, 86, 0.629, 0.590, 0.203, 20.5, 3, 2.8, 1.1),
    ('IND', 2022, 56, 56, 1883, 1160, 205, 33, 172, 585, 91, 25, 141, 69,
        412, 841, 161, 402, 175, 201, 0.624, 0.586, 0.238, 23.6, 7.6, 7.2, 4.4),
    ('IND', 2023, 69, 68, 2224, 1389, 271, 35, 236, 752, 83, 48, 159, 75,
        500, 1048, 195, 535, 194, 227, 0.605, 0.570, 0.246, 23.3, 9, 6.9, 5),
    ('IND', 2024, 73, 73, 2451, 1359, 258, 42, 216, 673, 105, 49, 120, 92,
        476, 1006, 218, 562, 189, 222, 0.616, 0.582, 0.216, 21.8, 10.4, 5.8, 4.9);
