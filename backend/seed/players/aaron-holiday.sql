-- https://www.nba.com/stats/player/1628988
-- https://www.basketball-reference.com/players/h/holidaa01.html
-- https://www.salaryswish.com/players/aaron-holiday

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aaron-holiday', 1628988, 'Aaron Holiday', 'PG', NULL,
    72, 185, '1996-09-30', 'USA', 'UCLA', 'UCLA',
    2018, 23, 8, '0', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 63, 15, 1021, 400, 122, 24, 98, 153, 42, 9, 67, 92,
        151, 338, 39, 103, 59, 68, 0.544, 0.504, 0.187, 12.6, 1.5, -1.7, 0.1),
    ('PHX', 2021, 22, 1, 358, 149, 55, 15, 40, 75, 18, 0, 28, 32,
        51, 124, 16, 36, 31, 33, 0.538, 0.476, 0.200, 14.9, 0.9, -0.8, 0.1),
    ('WAS', 2021, 41, 14, 663, 251, 67, 9, 58, 78, 24, 9, 39, 60,
        100, 214, 23, 67, 28, 35, 0.547, 0.521, 0.180, 11.3, 0.5, -2.1, 0),
    ('ATL', 2022, 63, 6, 845, 247, 74, 25, 49, 89, 37, 12, 36, 79,
        92, 220, 36, 88, 27, 32, 0.528, 0.500, 0.134, 9.4, 0.9, -2, 0),
    ('HOU', 2023, 78, 1, 1269, 514, 123, 23, 100, 140, 42, 6, 53, 125,
        186, 417, 84, 217, 58, 63, 0.578, 0.547, 0.167, 11.5, 2.5, -1.5, 0.2),
    ('HOU', 2024, 62, 3, 792, 340, 78, 13, 65, 83, 19, 11, 37, 64,
        117, 268, 72, 181, 34, 41, 0.594, 0.571, 0.168, 12.2, 2, -0.2, 0.3),
    ('HOU', 2025, 57, 1, 781, 312, 58, 13, 45, 60, 27, 5, 38, 72,
        105, 252, 67, 170, 35, 41, 0.578, 0.550, 0.166, 10.1, 1.4, -2.4, -0.1);
