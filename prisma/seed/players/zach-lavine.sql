-- https://www.nba.com/stats/player/203897
-- https://www.basketball-reference.com/players/l/lavinza01.html
-- https://www.salaryswish.com/players/zach-lavine

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zach-lavine', 203897, 'Zach LaVine', 'SG', NULL,
    77, 200, '1995-03-10', 'USA', 'UCLA', 'UCLA',
    2014, 13, 12, '8', 45999660
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 67, 67, 2328, 1635, 308, 22, 286, 303, 41, 23, 171, 120,
        565, 1186, 185, 475, 320, 375, 0.605, 0.554, 0.288, 20, 5.8, 2.4, 2.6),
    ('CHI', 2022, 77, 77, 2768, 1913, 345, 42, 303, 327, 69, 18, 194, 159,
        673, 1388, 204, 544, 363, 428, 0.607, 0.558, 0.283, 19, 7.1, 1.9, 2.7),
    ('CHI', 2023, 25, 23, 872, 487, 129, 8, 121, 98, 21, 8, 52, 57,
        170, 376, 59, 169, 88, 103, 0.578, 0.531, 0.238, 15.1, 1.5, 0.1, 0.5),
    ('TOT', 2024, 74, 74, 2602, 1724, 315, 22, 293, 310, 58, 12, 208, 121,
        625, 1223, 239, 536, 235, 285, 0.639, 0.609, 0.253, 17.3, 5.1, 0.7, 1.8),
    ('CHI', 2024, 42, 42, 1432, 1007, 202, 12, 190, 189, 39, 10, 121, 64,
        363, 710, 136, 305, 145, 182, 0.637, 0.607, 0.266, 18.4, 3, 1.6, 1.3),
    ('SAC', 2024, 32, 32, 1170, 717, 113, 10, 103, 121, 19, 2, 87, 57,
        262, 513, 103, 231, 90, 103, 0.642, 0.611, 0.237, 15.9, 2.1, -0.4, 0.5),
    ('SAC', 2025, 39, 37, 1224, 748, 108, 8, 100, 89, 28, 10, 74, 81,
        262, 547, 99, 254, 125, 142, 0.614, 0.569, 0.237, 14.7, 1.3, -1.5, 0.2);
