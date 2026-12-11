-- https://www.nba.com/stats/player/201566
-- https://www.basketball-reference.com/players/w/westbru01.html
-- https://www.salaryswish.com/players/russell-westbrook

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'russell-westbrook', 201566, 'Russell Westbrook', 'PG', NULL,
    76, 200, '1988-11-12', 'USA', 'UCLA', 'UCLA',
    2008, 4, 18, '18', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 78, 78, 2678, 1441, 580, 110, 470, 550, 75, 20, 295, 235,
        548, 1233, 79, 265, 266, 399, 0.512, 0.476, 0.273, 15, 1.7, -1.6, 0.2),
    ('TOT', 2022, 73, 24, 2126, 1159, 423, 89, 334, 551, 76, 33, 255, 162,
        432, 991, 89, 286, 206, 314, 0.513, 0.481, 0.277, 16.1, 1.9, 0.2, 1.2),
    ('LAC', 2022, 21, 21, 635, 332, 102, 30, 72, 160, 23, 10, 71, 41,
        128, 262, 26, 73, 50, 76, 0.562, 0.538, 0.252, 17.8, 1.2, 0.8, 0.5),
    ('LAL', 2022, 52, 3, 1491, 827, 321, 59, 262, 391, 53, 23, 184, 121,
        304, 729, 63, 213, 156, 238, 0.496, 0.460, 0.288, 15.3, 0.7, -0.1, 0.7),
    ('LAC', 2023, 68, 11, 1529, 754, 343, 93, 250, 306, 74, 23, 144, 121,
        301, 663, 42, 154, 110, 160, 0.514, 0.486, 0.252, 16.2, 2.1, 0.5, 1),
    ('DEN', 2024, 75, 36, 2092, 994, 370, 102, 268, 457, 106, 37, 242, 188,
        373, 831, 94, 291, 154, 233, 0.532, 0.505, 0.238, 14.3, 1.9, -1.1, 0.5),
    ('SAC', 2025, 64, 58, 1853, 971, 348, 80, 268, 426, 83, 12, 209, 147,
        358, 839, 128, 379, 127, 183, 0.528, 0.503, 0.259, 15.1, 0.4, -0.4, 0.7);
