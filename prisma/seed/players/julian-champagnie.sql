-- https://www.nba.com/stats/player/1630577
-- https://www.basketball-reference.com/players/c/champju02.html
-- https://www.salaryswish.com/players/julian-champagnie
-- https://www.nba.com/spurs/news/spurs-claim-julian-champagnie-off-waivers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'julian-champagnie', 1630577, 'Julian Champagnie', 'SF', NULL,
    79, 217, '2001-06-29', 'USA', 'St. John''s', 'St. John''s',
    2022, NULL, 4, '30', 3000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 17, 3, 320, 165, 60, 10, 50, 10, 6, 5, 11, 26,
        59, 130, 33, 82, 14, 17, 0.600, 0.581, 0.192, 13.4, 0.4, -3.3, -0.1),
    ('PHI', 2022, 2, 0, 7, 0, 0, 0, 0, 0, 1, 0, 0, 0,
        0, 2, 0, 1, 0, 0, 0.000, 0.000, 0.128, -3.8, 0, -13.5, 0),
    ('SAS', 2022, 15, 3, 313, 165, 60, 10, 50, 10, 5, 5, 11, 26,
        59, 128, 33, 81, 14, 17, 0.609, 0.590, 0.193, 13.8, 0.4, -3, -0.1),
    ('SAS', 2023, 74, 59, 1468, 504, 206, 42, 164, 103, 48, 42, 57, 77,
        164, 402, 101, 277, 75, 92, 0.570, 0.534, 0.144, 10.6, 1.8, -1.9, 0),
    ('SAS', 2024, 82, 29, 1932, 815, 318, 67, 251, 111, 61, 35, 74, 114,
        276, 665, 178, 480, 85, 94, 0.577, 0.549, 0.172, 12.2, 2.5, -1.3, 0.4),
    ('SAS', 2025, 82, 68, 2266, 911, 473, 74, 399, 127, 62, 38, 69, 131,
        301, 689, 195, 512, 114, 135, 0.609, 0.578, 0.152, 13.1, 6.2, 1.4, 1.9);
