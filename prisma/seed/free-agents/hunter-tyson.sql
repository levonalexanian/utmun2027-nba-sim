-- https://www.nba.com/stats/player/1641816
-- https://www.basketball-reference.com/players/t/tysonhu01.html
-- https://www.salaryswish.com/players/hunter-tyson
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'hunter-tyson', 1641816, 'Hunter Tyson', 'PF', NULL,
    80, 215, '2000-06-13', 'USA', 'Clemson', NULL,
    2023, 37, 3, 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2023, 18, 0, 48, 20, 9, 1, 8, 2, 1, 0, 2, 10,
        8, 20, 4, 14, 0, 0, 0.5000, 0.5000, 0.2, 6, 0, -8.9, -0.1),
    ('DEN', 2024, 51, 2, 400, 134, 78, 25, 53, 20, 10, 6, 14, 44,
        45, 120, 23, 74, 21, 28, 0.5063, 0.4708, 0.155, 9, 0.4, -4.8, -0.3),
    ('DEN', 2025, 21, 2, 162, 46, 36, 4, 32, 17, 2, 1, 5, 13,
        14, 52, 7, 33, 11, 13, 0.3985, 0.3365, 0.168, 6.4, 0, -6.8, -0.2);
