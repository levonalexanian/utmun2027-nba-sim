-- https://www.nba.com/stats/player/1626153
-- https://www.basketball-reference.com/players/w/wrighde01.html
-- https://www.salaryswish.com/players/delon-wright
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'delon-wright', 1626153, 'Delon Wright', 'PG', 'SG',
    77, 185, '1992-04-26', 'USA', 'Utah', NULL,
    2015, 20, 10, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 77, 8, 1452, 342, 220, 50, 170, 188, 93, 19, 45, 56,
        122, 269, 44, 116, 54, 63, 0.5763, 0.5353, 0.103, 13.8, 3.6, 2.2, 1.6),
    ('WAS', 2022, 50, 14, 1221, 369, 180, 58, 122, 194, 92, 17, 44, 59,
        138, 291, 41, 119, 52, 60, 0.5813, 0.5447, 0.129, 16.3, 3.7, 3.4, 1.7),
    ('TOT', 2023, 47, 1, 742, 210, 86, 19, 67, 119, 54, 11, 14, 32,
        74, 188, 25, 68, 37, 45, 0.5053, 0.4601, 0.128, 13.6, 1.7, 0.4, 0.5),
    ('MIA', 2023, 14, 1, 286, 76, 27, 6, 21, 37, 19, 3, 3, 10,
        26, 66, 11, 30, 13, 16, 0.5203, 0.4773, 0.119, 12.9, 0.8, 0.3, 0.2),
    ('WAS', 2023, 33, 0, 456, 134, 59, 13, 46, 82, 35, 8, 11, 22,
        48, 122, 14, 38, 24, 29, 0.4972, 0.4508, 0.135, 14.1, 0.9, 0.5, 0.3),
    ('TOT', 2024, 40, 7, 635, 125, 66, 27, 39, 77, 35, 12, 22, 25,
        45, 131, 20, 73, 15, 25, 0.4401, 0.4198, 0.113, 9.2, 0.7, -1.4, 0.1),
    ('MIL', 2024, 26, 2, 405, 65, 46, 15, 31, 48, 23, 9, 14, 17,
        22, 82, 12, 49, 9, 16, 0.3650, 0.3415, 0.112, 7.4, 0.2, -2.5, -0.1),
    ('NYK', 2024, 14, 5, 230, 60, 20, 12, 8, 29, 12, 3, 8, 8,
        23, 49, 8, 24, 6, 9, 0.5665, 0.5510, 0.115, 12.4, 0.5, 0.5, 0.1);
