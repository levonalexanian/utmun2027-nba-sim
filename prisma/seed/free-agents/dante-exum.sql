-- https://www.nba.com/stats/player/203957
-- https://www.basketball-reference.com/players/e/exumda01.html
-- https://www.salaryswish.com/players/dante-exum
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'dante-exum', 203957, 'Dante Exum', 'PG', NULL,
    77, 214, '1995-07-13', 'Australia', NULL, 'Australian Institute of Sport',
    2014, 5, 10, 3303770
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2023, 55, 17, 1088, 428, 149, 25, 124, 157, 22, 5, 49, 85,
        161, 302, 53, 108, 53, 68, 0.6447, 0.6209, 0.15, 13.7, 2.9, -0.6, 0.4),
    ('DAL', 2024, 20, 13, 372, 174, 33, 4, 29, 56, 12, 3, 22, 34,
        64, 134, 23, 53, 23, 31, 0.5893, 0.5634, 0.196, 13.6, 0.6, -2.3, 0);
