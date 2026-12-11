-- https://www.nba.com/stats/player/1630191
-- https://www.basketball-reference.com/players/s/stewais01.html
-- https://www.salaryswish.com/players/isaiah-stewart

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaiah-stewart', 1630191, 'Isaiah Stewart', 'C', 'PF',
    80, 250, '2001-05-22', 'USA', 'Washington', 'Washington',
    2020, 16, 6, '28', 15000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 71, 71, 1816, 589, 617, 226, 391, 82, 22, 78, 85, 211,
        250, 490, 15, 46, 74, 103, 0.550, 0.526, 0.146, 14, 3.4, -3.3, -0.6),
    ('DET', 2022, 50, 47, 1414, 567, 403, 115, 288, 70, 20, 34, 68, 133,
        195, 441, 67, 205, 110, 149, 0.560, 0.518, 0.173, 13.1, 2, -2.1, 0),
    ('DET', 2023, 46, 45, 1423, 503, 305, 74, 231, 73, 17, 38, 66, 99,
        186, 382, 67, 175, 64, 85, 0.600, 0.575, 0.145, 11.3, 1.7, -2.3, -0.1),
    ('DET', 2024, 72, 4, 1434, 435, 399, 130, 269, 123, 28, 101, 68, 183,
        176, 315, 17, 53, 66, 87, 0.616, 0.586, 0.124, 14.6, 4.3, 0.6, 0.9),
    ('DET', 2025, 58, 13, 1317, 581, 290, 96, 194, 66, 16, 93, 67, 166,
        221, 402, 40, 120, 99, 131, 0.632, 0.600, 0.166, 15.2, 4.1, 0, 0.7);
