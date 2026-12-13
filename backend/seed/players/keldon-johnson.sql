-- https://www.nba.com/stats/player/1629640
-- https://www.basketball-reference.com/players/j/johnske04.html
-- https://www.salaryswish.com/players/keldon-johnson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keldon-johnson', 1629640, 'Keldon Johnson', 'SF', NULL,
    78, 220, '1999-10-11', 'USA', 'Kentucky', 'Kentucky',
    2019, 29, 7, '3', 17500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 75, 74, 2392, 1278, 457, 80, 377, 158, 58, 14, 92, 148,
        471, 1011, 159, 399, 177, 234, 0.574, 0.545, 0.213, 15.2, 4.9, -0.5, 0.9),
    ('SAS', 2022, 63, 63, 2063, 1385, 318, 56, 262, 183, 46, 11, 134, 125,
        503, 1113, 134, 407, 245, 327, 0.551, 0.512, 0.279, 15.3, 1.3, -1.8, 0.1),
    ('SAS', 2023, 69, 27, 2038, 1084, 377, 95, 282, 195, 51, 20, 100, 149,
        391, 862, 127, 367, 175, 221, 0.565, 0.527, 0.219, 14.2, 3, -1.7, 0.2),
    ('SAS', 2024, 77, 0, 1838, 979, 371, 112, 259, 125, 49, 22, 77, 115,
        371, 770, 87, 274, 150, 194, 0.572, 0.538, 0.216, 15.6, 3.2, -1.6, 0.2),
    ('SAS', 2025, 82, 0, 1911, 1081, 440, 137, 303, 111, 46, 11, 70, 162,
        414, 797, 99, 273, 154, 194, 0.613, 0.582, 0.210, 17.3, 6.4, 0.9, 1.4);
