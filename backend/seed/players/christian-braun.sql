-- https://www.nba.com/stats/player/1631128
-- https://www.basketball-reference.com/players/b/braunch01.html
-- https://www.salaryswish.com/players/christian-braun

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'christian-braun', 1631128, 'Christian Braun', 'SG', NULL,
    78, 220, '2001-04-17', 'USA', 'Kansas', 'Kansas',
    2022, 21, 4, '0', 4921797
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2022, 76, 6, 1181, 360, 181, 48, 133, 59, 41, 17, 35, 101,
        143, 289, 34, 96, 40, 64, 0.568, 0.554, 0.130, 10.3, 1.9, -2.4, -0.1),
    ('DEN', 2023, 82, 4, 1656, 600, 306, 79, 227, 132, 42, 35, 55, 137,
        222, 483, 63, 164, 93, 134, 0.554, 0.525, 0.157, 12.1, 3.4, -1.9, 0.0),
    ('DEN', 2024, 79, 77, 2675, 1218, 410, 98, 312, 205, 85, 37, 81, 170,
        476, 821, 89, 224, 177, 214, 0.665, 0.634, 0.158, 16.0, 8.0, 0.3, 1.6),
    ('DEN', 2025, 44, 44, 1399, 526, 211, 61, 150, 120, 30, 12, 43, 103,
        202, 389, 43, 143, 79, 101, 0.607, 0.575, 0.148, 12.6, 3.0, -1.2, 0.3);
