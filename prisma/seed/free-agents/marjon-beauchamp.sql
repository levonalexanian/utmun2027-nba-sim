-- https://www.nba.com/stats/player/1630699
-- https://www.basketball-reference.com/players/b/beaucma01.html
-- https://www.salaryswish.com/players/marjon-beauchamp
-- https://www.nba.com/news/2026-free-agency-options-and-qualifying-offers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'marjon-beauchamp', 1630699, 'MarJon Beauchamp', 'SF', NULL,
    79, 199, '2000-10-12', 'USA', 'Yakima Valley Community College', 'NBA G League Ignite',
    2022, 24, 4, 395028
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2022, 52, 11, 701, 266, 115, 38, 77, 35, 21, 7, 45, 71,
        96, 243, 47, 142, 27, 37, 0.5130, 0.4918, 0.183, 8.2, 0.4, -4.8, -0.5),
    ('MIL', 2023, 48, 1, 608, 211, 99, 22, 77, 31, 13, 7, 27, 54,
        81, 166, 30, 75, 19, 28, 0.5916, 0.5783, 0.146, 9.7, 0.7, -3.2, -0.2),
    ('TOT', 2024, 35, 0, 156, 79, 44, 11, 33, 11, 4, 1, 15, 14,
        27, 65, 10, 29, 15, 20, 0.5352, 0.4923, 0.249, 12.3, 0.1, -4.3, -0.1),
    ('LAC', 2024, 3, 0, 17, 12, 3, 2, 1, 2, 0, 0, 1, 2,
        4, 7, 2, 3, 2, 4, 0.6849, 0.7143, 0.251, 22.3, 0.1, 4, 0),
    ('MIL', 2024, 26, 0, 122, 52, 32, 7, 25, 8, 3, 1, 13, 10,
        18, 47, 7, 21, 9, 12, 0.4973, 0.4574, 0.235, 8.5, -0.1, -6.5, -0.1),
    ('NYK', 2024, 6, 0, 17, 15, 9, 2, 7, 1, 1, 0, 1, 2,
        5, 11, 1, 5, 4, 4, 0.5878, 0.5000, 0.352, 29.8, 0.1, 3.7, 0),
    ('PHI', 2025, 14, 1, 196, 95, 32, 7, 25, 15, 9, 4, 13, 13,
        33, 76, 16, 47, 13, 19, 0.5631, 0.5395, 0.21, 13.4, 0.2, -1.6, 0);
