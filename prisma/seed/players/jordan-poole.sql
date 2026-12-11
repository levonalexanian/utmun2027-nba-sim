-- https://www.nba.com/stats/player/1629673
-- https://www.basketball-reference.com/players/p/poolejo01.html
-- https://www.salaryswish.com/players/jordan-poole

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-poole', 1629673, 'Jordan Poole', 'PG', 'SG',
    76, 194, '1999-06-19', 'USA', 'Michigan', 'Michigan',
    2019, 28, 7, '3', 31848215
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 76, 51, 2283, 1405, 260, 34, 226, 304, 60, 23, 187, 206,
        474, 1058, 211, 580, 246, 266, 0.598, 0.548, 0.260, 16.1, 6, 1, 1.7),
    ('GSW', 2022, 82, 43, 2458, 1675, 225, 32, 193, 369, 63, 21, 252, 214,
        550, 1278, 214, 637, 361, 415, 0.573, 0.514, 0.292, 14.6, 3.2, -1.9, 0.1),
    ('WAS', 2023, 78, 66, 2346, 1356, 212, 32, 180, 343, 86, 25, 188, 244,
        490, 1186, 184, 564, 192, 219, 0.529, 0.491, 0.264, 12.1, -0.6, -3.9, -1.2),
    ('WAS', 2024, 68, 68, 2001, 1391, 203, 31, 172, 303, 86, 27, 204, 201,
        457, 1057, 235, 622, 242, 274, 0.591, 0.544, 0.290, 16.6, 2, 0.4, 1.2),
    ('NOP', 2025, 39, 8, 933, 524, 77, 9, 68, 119, 22, 15, 69, 89,
        165, 444, 96, 288, 98, 114, 0.530, 0.480, 0.251, 11.5, 0.2, -3.5, -0.4);
