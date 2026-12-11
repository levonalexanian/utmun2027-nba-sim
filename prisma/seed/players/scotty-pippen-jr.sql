-- https://www.nba.com/stats/player/1630590
-- https://www.basketball-reference.com/players/p/pippesc02.html
-- https://www.salaryswish.com/players/scotty-pippen-jr
-- https://basketball.realgm.com/player/Scotty-Pippen-Jr/Summary/129709

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'scotty-pippen-jr', 1630590, 'Scotty Pippen Jr.', 'PG', NULL,
    74, 170, '2000-11-10', 'USA', 'Vanderbilt', 'Vanderbilt',
    2022, NULL, 4, '1', 2270735
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2022, 6, 0, 32, 14, 4, 2, 2, 2, 2, 1, 2, 3,
        4, 12, 1, 3, 5, 9, 0.439, 0.375, 0.237, 9.6, 0, -5.9, 0),
    ('MEM', 2023, 21, 16, 527, 271, 67, 22, 45, 98, 36, 10, 56, 60,
        100, 203, 30, 72, 41, 55, 0.596, 0.567, 0.230, 16.4, 1, 1.3, 0.4),
    ('MEM', 2024, 79, 21, 1683, 779, 259, 65, 194, 347, 103, 30, 138, 203,
        285, 594, 87, 219, 122, 171, 0.582, 0.553, 0.193, 15.8, 4.7, 1.9, 1.7),
    ('MEM', 2025, 10, 6, 212, 114, 22, 8, 14, 47, 19, 4, 27, 31,
        43, 96, 10, 32, 18, 23, 0.537, 0.500, 0.261, 14.7, 0.1, -2.8, 0);
