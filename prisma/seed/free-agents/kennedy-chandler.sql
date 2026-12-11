-- https://www.nba.com/stats/player/1631113
-- https://www.basketball-reference.com/players/c/chandke01.html
-- https://www.salaryswish.com/players/kennedy-chandler
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'kennedy-chandler', 1631113, 'Kennedy Chandler', 'PG', NULL,
    72, 170, '2002-09-16', 'USA', 'Tennessee', NULL,
    2022, 38, 2, 235460
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2022, 36, 0, 281, 78, 38, 9, 29, 58, 12, 5, 18, 15,
        35, 83, 2, 15, 6, 13, 0.4396, 0.4337, 0.158, 10.6, 0.3, -2.7, 0),
    ('UTA', 2025, 11, 2, 355, 165, 37, 6, 31, 74, 11, 2, 23, 23,
        61, 137, 15, 38, 28, 43, 0.5291, 0.5000, 0.207, 13, 0.2, -5.7, -0.3);
