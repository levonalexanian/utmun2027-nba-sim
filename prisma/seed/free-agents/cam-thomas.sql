-- https://www.nba.com/stats/player/1630560
-- https://www.basketball-reference.com/players/t/thomaca02.html
-- https://www.salaryswish.com/players/cam-thomas
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'cam-thomas', 1630560, 'Cam Thomas', 'SG', NULL,
    75, 210, '2001-10-13', 'Japan', 'LSU', NULL,
    2021, 27, 5, 6898538
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 67, 2, 1176, 570, 161, 16, 145, 78, 33, 8, 55, 66,
        218, 503, 47, 174, 87, 105, 0.5189, 0.4801, 0.221, 11.7, 0.8, -3.4, -0.4),
    ('BKN', 2022, 57, 4, 948, 604, 95, 8, 87, 78, 20, 7, 63, 55,
        201, 456, 51, 133, 151, 174, 0.5671, 0.4967, 0.278, 14.7, 1, -2.7, -0.2),
    ('BKN', 2023, 66, 51, 2075, 1482, 214, 28, 186, 192, 45, 16, 124, 138,
        526, 1190, 144, 396, 286, 334, 0.5542, 0.5025, 0.305, 16.1, 2.5, -1.2, 0.4),
    ('BKN', 2024, 25, 23, 781, 599, 83, 15, 68, 94, 15, 2, 62, 44,
        199, 454, 68, 195, 133, 151, 0.5755, 0.5132, 0.326, 18, 1.2, 0.3, 0.5),
    ('TOT', 2025, 42, 8, 881, 567, 71, 11, 60, 108, 9, 4, 74, 43,
        189, 461, 52, 168, 137, 169, 0.5296, 0.4664, 0.303, 12.6, -0.4, -5.2, -0.7),
    ('BKN', 2025, 24, 8, 582, 375, 43, 9, 34, 74, 4, 2, 48, 31,
        123, 308, 38, 117, 91, 108, 0.5274, 0.4610, 0.303, 12.3, -0.3, -5.1, -0.4),
    ('MIL', 2025, 18, 0, 299, 192, 28, 2, 26, 34, 5, 2, 26, 12,
        66, 153, 14, 51, 46, 61, 0.5338, 0.4771, 0.304, 13.1, -0.2, -5.3, -0.3);
