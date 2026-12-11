-- https://www.basketball-reference.com/players/m/maxeyty01.html
-- https://www.nba.com/stats/player/1630178
-- https://www.salaryswish.com/players/tyrese-maxey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyrese-maxey', 1630178, 'Tyrese Maxey', 'PG', 'SG',
    74, 200, '2000-11-04', 'USA', 'Kentucky', 'Kentucky',
    2020, 21, 6, '0', 37958760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 75, 74, 2650, 1311, 240, 26, 214, 321, 55, 32, 88, 156,
        483, 995, 132, 309, 213, 246, 0.594, 0.552, 0.202, 16.2, 7.3, 0.6, 1.8),
    ('PHI', 2022, 60, 41, 2016, 1218, 176, 23, 153, 212, 49, 8, 80, 132,
        439, 913, 160, 369, 180, 213, 0.605, 0.568, 0.241, 17.0, 5.4, 0.6, 1.3),
    ('PHI', 2023, 70, 70, 2626, 1816, 258, 36, 222, 433, 69, 33, 116, 151,
        638, 1419, 212, 569, 328, 378, 0.573, 0.524, 0.280, 19.8, 8.1, 3.1, 3.4),
    ('PHI', 2024, 52, 52, 1960, 1369, 174, 15, 159, 317, 91, 21, 124, 116,
        477, 1091, 161, 478, 254, 289, 0.562, 0.511, 0.298, 19.5, 3.8, 2.0, 2.0),
    ('PHI', 2025, 70, 70, 2661, 1980, 290, 24, 266, 461, 130, 55, 171, 151,
        694, 1501, 220, 599, 372, 417, 0.588, 0.536, 0.294, 21.9, 8.7, 5.4, 4.9);
