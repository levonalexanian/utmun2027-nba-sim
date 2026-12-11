-- https://www.nba.com/stats/player/203486
-- https://www.basketball-reference.com/players/p/plumlma01.html
-- https://www.salaryswish.com/players/mason-plumlee

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mason-plumlee', 203486, 'Mason Plumlee', 'C', NULL,
    84, 254, '1990-03-05', 'USA', 'Duke', 'Duke',
    2013, 22, 13, '45', 4782879
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 73, 73, 1793, 477, 565, 176, 389, 226, 61, 52, 100, 224,
        205, 320, 0, 2, 67, 171, 0.603, 0.641, 0.117, 14.7, 4.7, 0, 0.9),
    ('TOT', 2022, 79, 60, 2053, 857, 700, 229, 471, 245, 46, 47, 117, 217,
        329, 484, 0, 0, 199, 313, 0.689, 0.680, 0.152, 19.6, 7.9, 2.2, 2.2),
    ('CHA', 2022, 56, 56, 1596, 685, 541, 187, 354, 205, 35, 35, 87, 161,
        265, 396, 0, 0, 155, 256, 0.673, 0.669, 0.157, 20, 6.1, 2.4, 1.8),
    ('LAC', 2022, 23, 4, 457, 172, 159, 42, 117, 40, 11, 12, 30, 56,
        64, 88, 0, 0, 44, 57, 0.761, 0.727, 0.137, 18.2, 1.8, 1.4, 0.4),
    ('LAC', 2023, 46, 11, 674, 244, 234, 60, 174, 55, 14, 17, 36, 68,
        87, 153, 0, 6, 70, 99, 0.621, 0.569, 0.151, 15.8, 2, -0.8, 0.2),
    ('PHX', 2024, 74, 21, 1300, 333, 455, 116, 339, 134, 33, 47, 59, 154,
        125, 202, 0, 4, 83, 128, 0.645, 0.619, 0.108, 14.8, 3.7, -0.6, 0.5),
    ('TOT', 2025, 20, 3, 171, 31, 53, 17, 36, 20, 10, 0, 12, 17,
        11, 14, 0, 0, 9, 14, 0.769, 0.786, 0.079, 13, 0.5, 0.5, 0.1),
    ('CHA', 2025, 14, 2, 125, 26, 40, 10, 30, 16, 6, 0, 9, 10,
        9, 12, 0, 0, 8, 12, 0.752, 0.750, 0.089, 13.5, 0.4, 1.1, 0.1),
    ('SAS', 2025, 6, 1, 47, 5, 13, 7, 6, 4, 4, 0, 3, 7,
        2, 2, 0, 0, 1, 2, 0.868, 1.000, 0.053, 11.6, 0.2, -1.2, 0);
