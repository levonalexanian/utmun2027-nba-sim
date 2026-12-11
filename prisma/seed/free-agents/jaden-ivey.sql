-- https://www.nba.com/stats/player/1631093
-- https://www.basketball-reference.com/players/i/iveyja01.html
-- https://www.salaryswish.com/players/jaden-ivey
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'jaden-ivey', 1631093, 'Jaden Ivey', 'SG', NULL,
    75, 195, '2002-02-13', 'USA', 'Purdue', NULL,
    2022, 5, 4, 10107163
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2022, 74, 73, 2304, 1204, 288, 73, 215, 387, 61, 17, 237, 242,
        409, 983, 120, 350, 266, 356, 0.5282, 0.4771, 0.254, 12.1, 0, -3.3, -0.7),
    ('DET', 2023, 77, 61, 2217, 1185, 264, 86, 178, 296, 57, 41, 190, 204,
        417, 973, 124, 369, 227, 303, 0.5356, 0.4923, 0.249, 12.4, 0.5, -3.1, -0.6),
    ('DET', 2024, 30, 30, 898, 528, 124, 40, 84, 119, 28, 11, 89, 67,
        190, 413, 63, 154, 85, 116, 0.5689, 0.5363, 0.26, 14.7, 1.2, 0, 0.5),
    ('TOT', 2025, 37, 5, 670, 316, 91, 24, 67, 68, 23, 14, 41, 53,
        114, 256, 50, 134, 38, 47, 0.5711, 0.5430, 0.197, 13, 1.3, 0, 0.3),
    ('CHI', 2025, 4, 3, 115, 46, 19, 5, 14, 16, 8, 2, 6, 9,
        15, 36, 8, 21, 8, 9, 0.5756, 0.5278, 0.167, 14.9, 0.3, 0, 0.1),
    ('DET', 2025, 33, 2, 555, 270, 72, 19, 53, 52, 15, 12, 35, 44,
        99, 220, 42, 113, 30, 38, 0.5703, 0.5455, 0.204, 12.6, 1.1, 0.1, 0.3);
