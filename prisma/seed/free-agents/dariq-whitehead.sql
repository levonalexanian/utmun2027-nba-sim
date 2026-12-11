-- https://www.nba.com/stats/player/1641727
-- https://www.basketball-reference.com/players/w/whiteda01.html
-- https://www.salaryswish.com/players/dariq-whitehead
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'dariq-whitehead', 1641727, 'Dariq Whitehead', 'SF', NULL,
    78, 220, '2004-08-01', 'USA', 'Duke', NULL,
    2023, 22, 3, 3394530
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2023, 2, 0, 24, 3, 4, 0, 4, 3, 0, 1, 0, 0,
        1, 5, 0, 3, 1, 2, 0.2551, 0.2000, 0.106, 4.9, 0, -7.9, 0),
    ('BKN', 2024, 20, 0, 246, 114, 29, 4, 25, 12, 6, 1, 15, 22,
        39, 96, 33, 74, 3, 5, 0.5804, 0.5781, 0.201, 9.4, 0.1, -3.7, -0.1),
    ('MEM', 2025, 6, 2, 183, 98, 24, 2, 22, 9, 4, 0, 10, 13,
        37, 93, 19, 60, 5, 7, 0.5100, 0.5000, 0.241, 8.7, -0.2, -8, -0.3);
