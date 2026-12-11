-- https://www.nba.com/stats/player/1627732
-- https://www.basketball-reference.com/players/s/simmobe01.html
-- https://www.salaryswish.com/players/ben-simmons
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'ben-simmons', 1627732, 'Ben Simmons', 'PG', NULL,
    81, 245, '1996-07-20', 'Australia', 'LSU', NULL,
    2016, 1, 9, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2022, 42, 33, 1105, 291, 263, 40, 223, 256, 54, 24, 97, 139,
        133, 235, 0, 2, 25, 57, 0.5594, 0.5660, 0.143, 13.4, 2.2, 0.4, 0.7),
    ('BKN', 2023, 15, 12, 359, 92, 119, 31, 88, 86, 12, 9, 27, 36,
        43, 74, 0, 0, 6, 15, 0.5707, 0.5811, 0.13, 16.3, 1, 2.4, 0.4),
    ('TOT', 2024, 51, 24, 1120, 256, 241, 47, 194, 285, 38, 23, 102, 107,
        116, 223, 0, 0, 24, 33, 0.5389, 0.5202, 0.132, 12.4, 1.8, -0.5, 0.4),
    ('BKN', 2024, 33, 24, 825, 204, 172, 30, 142, 229, 26, 16, 88, 81,
        93, 170, 0, 0, 18, 26, 0.5622, 0.5471, 0.143, 12.6, 1.1, -1, 0.2),
    ('LAC', 2024, 18, 0, 295, 52, 69, 17, 52, 56, 12, 7, 14, 26,
        23, 53, 0, 0, 6, 7, 0.4636, 0.4340, 0.104, 11.9, 0.7, 0.9, 0.2);
