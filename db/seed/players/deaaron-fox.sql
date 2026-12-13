-- https://www.nba.com/stats/player/1628368
-- https://www.basketball-reference.com/players/f/foxde01.html
-- https://www.salaryswish.com/players/deaaron-fox

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deaaron-fox', 1628368, 'De''Aaron Fox', 'PG', NULL,
    75, 185, '1997-12-20', 'USA', 'Kentucky', 'Kentucky',
    2017, 5, 9, '4', 37096620
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2021, 59, 59, 2083, 1367, 231, 25, 206, 330, 68, 25, 168, 172,
        516, 1092, 74, 249, 261, 348, 0.549, 0.506, 0.291, 17.4, 2.5, -0.6, 0.7),
    ('SAC', 2022, 73, 73, 2435, 1826, 306, 40, 266, 447, 83, 23, 181, 172,
        682, 1331, 119, 367, 343, 440, 0.599, 0.557, 0.301, 21.8, 7.4, 2.5, 2.7),
    ('SAC', 2023, 74, 74, 2659, 1966, 340, 67, 273, 418, 150, 31, 194, 193,
        720, 1549, 214, 580, 312, 423, 0.567, 0.534, 0.310, 20.1, 6.5, 2.7, 3.2),
    ('TOT', 2024, 62, 62, 2241, 1459, 298, 54, 244, 392, 91, 25, 174, 164,
        539, 1163, 118, 381, 263, 318, 0.560, 0.514, 0.283, 18.3, 4.3, 0.4, 1.3),
    ('SAC', 2024, 45, 45, 1663, 1124, 225, 45, 180, 276, 66, 20, 133, 118,
        414, 883, 92, 286, 204, 246, 0.567, 0.521, 0.291, 19, 3.5, 1.2, 1.3),
    ('SAS', 2024, 17, 17, 578, 335, 73, 9, 64, 116, 25, 5, 41, 46,
        125, 280, 26, 95, 59, 72, 0.537, 0.493, 0.260, 16.3, 0.9, -2, 0),
    ('SAS', 2025, 72, 72, 2231, 1336, 270, 42, 228, 445, 89, 19, 164, 162,
        509, 1047, 131, 395, 187, 246, 0.578, 0.549, 0.249, 17.6, 6.4, 2.2, 2.4);
