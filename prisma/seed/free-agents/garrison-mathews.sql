-- https://www.nba.com/stats/player/1629726
-- https://www.basketball-reference.com/players/m/mathega01.html
-- https://www.salaryswish.com/players/garrison-mathews
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'garrison-mathews', 1629726, 'Garrison Mathews', 'SG', NULL,
    77, 215, '1996-10-24', 'USA', 'Lipscomb', NULL,
    NULL, NULL, 7, 627750
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 65, 33, 1712, 650, 190, 32, 158, 64, 57, 24, 41, 168,
        184, 461, 139, 386, 143, 180, 0.6016, 0.5499, 0.144, 11, 2.8, -2.3, -0.1),
    ('TOT', 2022, 54, 0, 686, 257, 73, 11, 62, 26, 24, 5, 19, 62,
        73, 201, 63, 180, 48, 53, 0.5728, 0.5199, 0.147, 9.7, 1, -2.4, -0.1),
    ('ATL', 2022, 9, 0, 84, 43, 11, 1, 10, 3, 1, 1, 1, 6,
        13, 31, 10, 25, 7, 8, 0.6228, 0.5806, 0.178, 14, 0.2, -1.7, 0),
    ('HOU', 2022, 45, 0, 602, 214, 62, 10, 52, 23, 23, 4, 18, 56,
        60, 170, 53, 155, 41, 45, 0.5638, 0.5088, 0.143, 9.1, 0.7, -2.5, -0.1),
    ('ATL', 2023, 66, 5, 992, 325, 92, 17, 75, 37, 20, 8, 19, 115,
        103, 226, 85, 193, 34, 42, 0.6647, 0.6438, 0.111, 8.9, 1.6, -3, -0.2),
    ('ATL', 2024, 47, 2, 830, 353, 87, 13, 74, 60, 26, 15, 31, 81,
        102, 257, 85, 218, 64, 78, 0.6059, 0.5623, 0.159, 11.2, 1.5, -1.6, 0.1),
    ('IND', 2025, 15, 1, 196, 78, 17, 2, 15, 10, 6, 3, 3, 19,
        21, 52, 17, 46, 19, 23, 0.6278, 0.5673, 0.141, 11.2, 0.4, -1.3, 0);
