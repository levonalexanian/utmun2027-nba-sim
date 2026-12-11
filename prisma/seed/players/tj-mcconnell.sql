-- https://www.nba.com/stats/player/204456
-- https://www.basketball-reference.com/players/m/mccontj01.html
-- https://www.salaryswish.com/players/tj-mcconnell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tj-mcconnell', 204456, 'T.J. McConnell', 'PG', NULL,
    73, 190, '1992-03-25', 'USA', 'Arizona', 'Arizona',
    2015, NULL, 11, '9', 10200000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2021, 27, 8, 652, 229, 90, 20, 70, 131, 29, 10, 29, 53,
        100, 208, 10, 33, 19, 23, 0.525, 0.505, 0.162, 15.1, 1.3, 0.9, 0.5),
    ('IND', 2022, 75, 6, 1526, 650, 234, 45, 189, 397, 81, 10, 143, 105,
        283, 521, 26, 59, 58, 68, 0.590, 0.568, 0.191, 16.8, 3.1, 0.5, 1),
    ('IND', 2023, 71, 4, 1291, 727, 191, 36, 155, 390, 72, 8, 108, 79,
        330, 593, 18, 44, 49, 62, 0.586, 0.572, 0.237, 20.9, 3.9, 3, 1.6),
    ('IND', 2024, 79, 1, 1415, 720, 193, 44, 149, 351, 83, 21, 109, 79,
        324, 624, 15, 49, 57, 77, 0.547, 0.531, 0.234, 18.4, 3.2, 1.2, 1.2),
    ('IND', 2025, 56, 4, 963, 525, 124, 22, 102, 287, 56, 10, 64, 62,
        242, 450, 16, 50, 25, 29, 0.567, 0.556, 0.232, 20.5, 2.6, 2.5, 1.1);
