-- https://www.nba.com/stats/player/1629610
-- https://www.basketball-reference.com/players/j/jeffrda01.html
-- https://www.salaryswish.com/players/daquan-jeffries
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'daquan-jeffries', 1629610, 'DaQuan Jeffries', 'SG', NULL,
    77, 222, '1997-08-30', 'USA', 'Oral Roberts, Tulsa', NULL,
    NULL, NULL, 7, 165197
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 3, 0, 9, 2, 2, 0, 2, 1, 0, 0, 0, 1,
        1, 2, 0, 1, 0, 0, 0.5000, 0.5000, 0.091, 8.4, 0, -4.9, 0),
    ('NYK', 2023, 17, 0, 46, 14, 5, 0, 5, 5, 0, 1, 3, 2,
        6, 17, 2, 10, 0, 2, 0.3915, 0.4118, 0.196, 3.1, -0.1, -8.1, -0.1),
    ('CHA', 2024, 47, 20, 1071, 315, 135, 37, 98, 53, 26, 25, 35, 99,
        118, 291, 55, 164, 24, 30, 0.5178, 0.5000, 0.135, 7.9, 0.6, -4.7, -0.7),
    ('SAC', 2025, 3, 0, 60, 31, 5, 3, 2, 1, 2, 0, 0, 9,
        11, 19, 4, 9, 5, 5, 0.7311, 0.6842, 0.15, 16.3, 0.2, -0.2, 0);
