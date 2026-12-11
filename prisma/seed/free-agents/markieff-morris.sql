-- https://www.nba.com/stats/player/202693
-- https://www.basketball-reference.com/players/m/morrima02.html
-- https://www.salaryswish.com/players/markieff-morris
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'markieff-morris', 202693, 'Markieff Morris', 'PF', NULL,
    81, 245, '1989-09-02', 'USA', 'Kansas', NULL,
    2011, 13, 14, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 17, 1, 298, 129, 45, 17, 28, 23, 6, 1, 20, 33,
        54, 114, 13, 39, 8, 9, 0.5468, 0.5307, 0.206, 10.9, 0.3, -1.9, 0),
    ('TOT', 2022, 35, 2, 355, 132, 71, 13, 58, 31, 9, 5, 18, 48,
        47, 115, 28, 71, 10, 10, 0.5528, 0.5304, 0.172, 10.4, 0.4, -2.7, -0.1),
    ('BKN', 2022, 27, 1, 285, 96, 59, 13, 46, 25, 8, 5, 14, 33,
        33, 82, 20, 49, 10, 10, 0.5556, 0.5244, 0.156, 10.7, 0.4, -1.9, 0),
    ('DAL', 2022, 8, 1, 70, 36, 12, 0, 12, 6, 1, 0, 4, 15,
        14, 33, 8, 22, 0, 0, 0.5455, 0.5455, 0.239, 9.1, 0, -5.8, -0.1),
    ('DAL', 2023, 26, 1, 216, 66, 39, 4, 35, 16, 5, 3, 12, 12,
        23, 68, 15, 42, 5, 6, 0.4672, 0.4485, 0.164, 6.6, -0.1, -5.3, -0.2),
    ('TOT', 2024, 15, 2, 165, 56, 23, 3, 20, 21, 2, 3, 5, 16,
        21, 70, 9, 36, 5, 6, 0.3855, 0.3643, 0.205, 6, -0.2, -7.6, -0.2),
    ('DAL', 2024, 7, 0, 41, 12, 8, 0, 8, 4, 1, 1, 2, 2,
        5, 22, 2, 13, 0, 0, 0.2727, 0.2727, 0.252, 0, -0.2, -13.1, -0.1),
    ('LAL', 2024, 8, 2, 124, 44, 15, 3, 12, 17, 1, 2, 3, 14,
        16, 48, 7, 23, 5, 6, 0.4344, 0.4062, 0.19, 7.9, 0, -5.8, -0.1);
