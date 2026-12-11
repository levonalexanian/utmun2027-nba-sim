-- https://www.nba.com/stats/player/2544
-- https://www.basketball-reference.com/players/j/jamesle01.html
-- https://www.salaryswish.com/players/lebron-james

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'lebron-james', 2544, 'LeBron James', 'SF', 'PF',
    81, 250, '1984-12-30', 'USA', 'St. Vincent–St. Mary High School',
    2003, 1, 23, '23', 52627153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 56, 56, 2084, 1695, 459, 63, 396, 349, 73, 59, 196, 121,
        640, 1221, 161, 448, 254, 336, 0.619, 0.590, 0.323, 26.2, 7.5, 7.7, 5.1),
    ('LAL', 2022, 55, 54, 1954, 1590, 457, 65, 392, 375, 50, 32, 178, 88,
        609, 1219, 121, 377, 251, 327, 0.583, 0.549, 0.333, 23.9, 5.6, 6.1, 4.0),
    ('LAL', 2023, 71, 71, 2504, 1822, 518, 61, 457, 589, 89, 38, 245, 78,
        685, 1269, 149, 363, 303, 404, 0.630, 0.599, 0.292, 23.7, 8.5, 6.5, 5.4),
    ('LAL', 2024, 70, 70, 2444, 1710, 546, 72, 474, 575, 70, 39, 260, 99,
        651, 1270, 149, 396, 259, 331, 0.604, 0.571, 0.301, 22.7, 7.7, 5.6, 4.7),
    ('LAL', 2025, 60, 60, 1989, 1256, 364, 43, 321, 432, 72, 35, 179, 81,
        473, 919, 77, 243, 233, 316, 0.594, 0.557, 0.272, 20.8, 5.4, 3.5, 2.8);
