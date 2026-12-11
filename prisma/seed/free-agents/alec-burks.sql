-- https://www.nba.com/stats/player/202692
-- https://www.basketball-reference.com/players/b/burksal01.html
-- https://www.salaryswish.com/players/alec-burks
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'alec-burks', 202692, 'Alec Burks', 'SG', NULL,
    77, 214, '1991-07-20', 'USA', 'Colorado', NULL,
    2011, 12, 14, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 81, 44, 2318, 944, 397, 47, 350, 239, 85, 26, 91, 215,
        285, 728, 157, 389, 217, 264, 0.5591, 0.4993, 0.177, 13.7, 6.1, 0.8, 1.7),
    ('DET', 2022, 51, 8, 1122, 652, 158, 19, 139, 114, 38, 8, 58, 98,
        200, 459, 99, 239, 153, 188, 0.6018, 0.5436, 0.228, 16.5, 2.5, 1.2, 0.9),
    ('TOT', 2023, 66, 1, 1212, 689, 150, 24, 126, 88, 28, 12, 48, 75,
        210, 569, 124, 330, 145, 167, 0.5362, 0.4780, 0.244, 12.9, 1.4, -2.3, -0.1),
    ('DET', 2023, 43, 0, 901, 540, 110, 16, 94, 68, 21, 11, 32, 64,
        160, 406, 99, 247, 121, 134, 0.5807, 0.5160, 0.235, 15.1, 1.7, -0.4, 0.4),
    ('NYK', 2023, 23, 1, 311, 149, 40, 8, 32, 20, 7, 1, 16, 11,
        50, 163, 25, 83, 24, 33, 0.4197, 0.3834, 0.269, 6.5, -0.4, -7.8, -0.5),
    ('MIA', 2024, 49, 14, 863, 356, 124, 15, 109, 55, 28, 7, 29, 37,
        115, 271, 88, 207, 38, 49, 0.6084, 0.5867, 0.165, 12.8, 1.8, 0.3, 0.5);
