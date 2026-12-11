-- https://www.nba.com/stats/player/1628998
-- https://www.basketball-reference.com/players/m/martico01.html
-- https://www.salaryswish.com/players/cody-martin
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'cody-martin', 1628998, 'Cody Martin', 'SF', NULL,
    78, 205, '1995-09-28', 'USA', 'NC State, Nevada', NULL,
    2019, 36, 7, 165197
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 71, 11, 1866, 544, 285, 82, 203, 179, 88, 32, 61, 116,
        204, 423, 61, 159, 75, 107, 0.5786, 0.5544, 0.121, 12.7, 3.9, -0.5, 0.7),
    ('CHA', 2022, 7, 0, 134, 35, 24, 8, 16, 11, 4, 1, 2, 13,
        14, 36, 3, 14, 4, 7, 0.4478, 0.4306, 0.129, 8.7, 0.1, -4.6, -0.1),
    ('CHA', 2023, 28, 22, 753, 211, 109, 19, 90, 104, 32, 18, 44, 48,
        82, 215, 27, 86, 20, 33, 0.4597, 0.4442, 0.161, 9.2, -0.2, -3.5, -0.3),
    ('TOT', 2024, 53, 8, 1173, 358, 224, 53, 171, 105, 56, 32, 51, 95,
        136, 325, 43, 151, 43, 61, 0.5088, 0.4846, 0.147, 11.3, 1.3, -1.7, 0.1),
    ('CHA', 2024, 39, 8, 967, 306, 176, 40, 136, 89, 43, 26, 42, 72,
        116, 268, 40, 124, 34, 49, 0.5284, 0.5075, 0.146, 11.7, 1.3, -1.2, 0.2),
    ('PHX', 2024, 14, 0, 206, 52, 48, 13, 35, 16, 13, 6, 9, 23,
        20, 57, 3, 27, 9, 12, 0.4175, 0.3772, 0.153, 9.5, 0, -4, -0.1),
    ('IND', 2025, 4, 0, 55, 7, 14, 1, 13, 2, 4, 2, 4, 5,
        2, 10, 0, 5, 3, 6, 0.2769, 0.2000, 0.128, 3, -0.1, -8, -0.1);
