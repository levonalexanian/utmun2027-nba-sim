-- https://www.nba.com/stats/player/1630595
-- https://www.basketball-reference.com/players/c/cunnica01.html
-- https://www.salaryswish.com/players/cade-cunningham

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cade-cunningham', 1630595, 'Cade Cunningham', 'PG', 'SG',
    78, 220, '2001-09-25', 'USA', 'Oklahoma State', 'Oklahoma State',
    2021, 1, 5, '2', 46394100
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 64, 64, 2088, 1114, 354, 58, 296, 356, 78, 43, 234, 200,
        429, 1031, 114, 363, 142, 168, 0.504, 0.471, 0.275, 13.1, -0.5, -1.6, 0.2),
    ('DET', 2022, 12, 12, 400, 239, 74, 12, 62, 72, 10, 7, 39, 34,
        93, 224, 17, 61, 36, 43, 0.492, 0.453, 0.300, 14, -0.1, -0.7, 0.1),
    ('DET', 2023, 62, 62, 2074, 1405, 268, 33, 235, 464, 56, 22, 212, 153,
        524, 1167, 119, 335, 238, 274, 0.546, 0.500, 0.308, 17.1, 1.8, 0.3, 1.2),
    ('DET', 2024, 70, 70, 2452, 1830, 425, 56, 369, 638, 71, 53, 309, 195,
        684, 1457, 149, 418, 313, 370, 0.565, 0.521, 0.332, 20.6, 5.9, 3.9, 3.7),
    ('DET', 2025, 64, 64, 2172, 1531, 355, 56, 299, 634, 92, 54, 236, 196,
        548, 1189, 125, 366, 310, 382, 0.564, 0.513, 0.305, 21.6, 7.9, 6.3, 4.6);
