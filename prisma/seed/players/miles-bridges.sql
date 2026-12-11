-- https://www.nba.com/stats/player/1628970?PerMode=Totals
-- https://www.basketball-reference.com/players/b/bridgmi02.html
-- https://www.salaryswish.com/players/miles-bridges

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'miles-bridges', 1628970, 'Miles Bridges', 'PF', 'SF',
    79, 225, '1998-03-21', 'USA', 'Michigan State', 'Michigan State',
    2018, 12, 7, '0', 25000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 80, 80, 2837, 1613, 559, 90, 469, 300, 74, 67, 150, 193,
        596, 1214, 154, 465, 267, 333, 0.593, 0.554, 0.226, 17.9, 7.2, 1.5, 2.5),
    ('CHA', 2023, 69, 67, 2581, 1449, 505, 71, 434, 231, 65, 33, 138, 118,
        559, 1210, 157, 450, 174, 211, 0.556, 0.527, 0.247, 15.4, 2.2, -1.1, 0.6),
    ('CHA', 2024, 64, 64, 2029, 1300, 481, 72, 409, 248, 44, 45, 136, 93,
        469, 1089, 141, 450, 221, 254, 0.541, 0.495, 0.280, 17.7, 3.2, 1.8, 2.0),
    ('CHA', 2025, 77, 77, 2387, 1314, 450, 75, 375, 246, 46, 34, 107, 131,
        479, 1042, 148, 445, 208, 253, 0.570, 0.531, 0.223, 16.0, 6.5, 1.1, 1.9);
