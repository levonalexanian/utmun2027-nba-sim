-- https://www.nba.com/stats/player/1641716
-- https://www.basketball-reference.com/players/w/walkeja02.html
-- https://www.salaryswish.com/players/jarace-walker

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jarace-walker', 1641716, 'Jarace Walker', 'PF', NULL,
    79, 235, '2003-09-04', 'USA', 'Houston', 'Houston',
    2023, 8, 3, '5', 6665520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2023, 33, 0, 340, 120, 63, 12, 51, 40, 15, 11, 17, 29,
        45, 110, 22, 55, 8, 9, 0.527, 0.509, 0.161, 11.8, 0.4, 0.2, 0.2),
    ('IND', 2024, 75, 5, 1187, 461, 229, 25, 204, 110, 54, 25, 78, 115,
        170, 360, 75, 185, 46, 69, 0.590, 0.576, 0.171, 11.9, 1.6, -0.9, 0.3),
    ('IND', 2025, 76, 41, 1953, 884, 391, 49, 342, 192, 63, 26, 139, 124,
        307, 733, 133, 356, 137, 183, 0.543, 0.510, 0.207, 11.5, 0.5, -2.4, -0.2);
