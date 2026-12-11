-- https://www.basketball-reference.com/players/c/clarkjo01.html
-- https://www.nba.com/stats/player/203903
-- https://www.salaryswish.com/players/jordan-clarkson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-clarkson', 203903, 'Jordan Clarkson', 'SG', 'PG',
    77, 194, '1992-06-07', 'Philippines', 'Missouri', 'Missouri',
    2014, 46, 12, '00', 14285714
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 79, 1, 2141, 1266, 273, 67, 206, 194, 66, 16, 129, 149,
        466, 1113, 190, 597, 144, 174, 0.532, 0.504, 0.268, 14.9, 3.5, -0.6, 0.7),
    ('UTA', 2022, 61, 61, 1988, 1271, 246, 72, 174, 270, 33, 13, 186, 120,
        458, 1031, 155, 459, 200, 245, 0.558, 0.519, 0.278, 14.7, 1.7, -1.4, 0.3),
    ('UTA', 2023, 55, 19, 1682, 942, 188, 49, 139, 277, 35, 6, 146, 81,
        337, 816, 91, 309, 177, 201, 0.521, 0.469, 0.261, 12.7, 0.2, -4.5, -1.1),
    ('UTA', 2024, 37, 9, 962, 600, 118, 25, 93, 138, 31, 9, 86, 52,
        201, 493, 84, 232, 114, 143, 0.540, 0.493, 0.278, 14.5, 0.4, -1.5, 0.1),
    ('NYK', 2025, 72, 1, 1279, 622, 127, 62, 65, 96, 30, 9, 63, 123,
        237, 526, 70, 214, 78, 94, 0.548, 0.517, 0.211, 11.6, 1.9, -3.3, -0.4);
