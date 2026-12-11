-- https://www.nba.com/stats/player/1641723
-- https://www.basketball-reference.com/players/b/bufkiko01.html
-- https://www.salaryswish.com/players/kobe-bufkin
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'kobe-bufkin', 1641723, 'Kobe Bufkin', 'SG', NULL,
    77, 195, '2003-09-21', 'USA', 'Michigan', NULL,
    2023, 15, 3, 5612267
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2023, 17, 0, 196, 81, 33, 6, 27, 27, 7, 5, 10, 20,
        34, 92, 9, 40, 4, 8, 0.4240, 0.4185, 0.224, 9.1, -0.1, -4.5, -0.1),
    ('ATL', 2024, 10, 0, 124, 53, 21, 5, 16, 17, 3, 2, 8, 9,
        18, 47, 4, 19, 13, 18, 0.4825, 0.4255, 0.208, 10.5, 0, -4, -0.1),
    ('LAL', 2025, 16, 1, 119, 46, 13, 1, 12, 10, 2, 3, 5, 9,
        15, 50, 5, 26, 11, 12, 0.4161, 0.3500, 0.221, 6.2, -0.1, -9.4, -0.2);
