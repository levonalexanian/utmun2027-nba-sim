-- https://www.nba.com/stats/player/1627777
-- https://www.basketball-reference.com/players/n/niangge01.html
-- https://www.salaryswish.com/players/georges-niang
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'georges-niang', 1627777, 'Georges Niang', 'PF', NULL,
    79, 245, '1993-06-17', 'USA', 'Iowa State', NULL,
    2016, 50, 10, 8200000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 76, 7, 1736, 700, 203, 25, 178, 102, 30, 13, 59, 190,
        246, 563, 156, 387, 52, 59, 0.5943, 0.5755, 0.168, 10.7, 2.8, -1.9, 0),
    ('PHI', 2022, 78, 1, 1512, 637, 185, 19, 166, 77, 30, 14, 54, 145,
        222, 502, 154, 384, 39, 45, 0.6104, 0.5956, 0.17, 10.9, 2.5, -1.4, 0.2),
    ('CLE', 2023, 82, 10, 1831, 768, 278, 22, 256, 98, 30, 18, 72, 192,
        284, 632, 149, 396, 51, 60, 0.5832, 0.5672, 0.176, 9.9, 2.4, -2.9, -0.4),
    ('TOT', 2024, 79, 3, 1697, 784, 272, 47, 225, 111, 28, 14, 82, 201,
        286, 620, 166, 409, 46, 58, 0.6073, 0.5952, 0.179, 11.2, 2.9, -2.3, -0.1),
    ('ATL', 2024, 28, 2, 644, 339, 83, 13, 70, 44, 11, 7, 34, 72,
        120, 272, 76, 184, 23, 29, 0.5952, 0.5809, 0.203, 11.4, 0.7, -3.1, -0.2),
    ('CLE', 2024, 51, 1, 1053, 445, 189, 34, 155, 67, 17, 7, 48, 129,
        166, 348, 90, 225, 23, 29, 0.6168, 0.6063, 0.165, 11.1, 2.2, -1.8, 0.1);
