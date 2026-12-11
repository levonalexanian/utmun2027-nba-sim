-- https://www.nba.com/stats/player/1631246
-- https://www.basketball-reference.com/players/w/willivi01.html
-- https://www.salaryswish.com/players/vince-williams-jr
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'vince-williams-jr', 1631246, 'Vince Williams Jr.', 'SG', 'PG',
    76, 205, '2000-08-30', 'USA', 'VCU', NULL,
    2022, 47, 4, 2301587
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2022, 15, 1, 105, 30, 15, 4, 11, 4, 6, 2, 5, 12,
        12, 40, 4, 28, 2, 2, 0.3669, 0.3500, 0.181, 3.9, -0.1, -8.5, -0.2),
    ('MEM', 2023, 52, 33, 1436, 521, 290, 59, 231, 175, 47, 34, 92, 135,
        169, 379, 79, 209, 104, 130, 0.5972, 0.5501, 0.158, 12.8, 2.8, -0.7, 0.5),
    ('MEM', 2024, 27, 5, 499, 179, 98, 22, 76, 55, 12, 7, 33, 45,
        67, 167, 26, 95, 19, 24, 0.5041, 0.4790, 0.17, 9.2, 0.4, -2.8, -0.1),
    ('TOT', 2025, 40, 12, 820, 300, 155, 39, 116, 166, 29, 16, 70, 80,
        103, 292, 55, 177, 39, 50, 0.4777, 0.4469, 0.195, 10.7, 0.1, -1, 0.2),
    ('MEM', 2025, 34, 12, 736, 272, 136, 34, 102, 150, 27, 14, 63, 71,
        93, 264, 49, 159, 37, 46, 0.4785, 0.4451, 0.196, 10.8, 0.2, -0.9, 0.2),
    ('UTA', 2025, 6, 0, 84, 28, 19, 5, 14, 16, 2, 2, 7, 9,
        10, 28, 6, 18, 2, 4, 0.4704, 0.4643, 0.18, 9.8, 0, -2, 0);
