-- https://www.basketball-reference.com/players/g/garzalu01.html
-- https://www.nba.com/stats/player/1630568
-- https://www.salaryswish.com/players/luka-garza

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'luka-garza', 1630568, 'Luka Garza', 'C', NULL,
    82, 243, '1998-12-27', 'USA', 'Iowa', 'Iowa',
    2021, 52, 5, '52', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 32, 5, 389, 186, 100, 58, 42, 20, 9, 6, 18, 55,
        66, 147, 16, 49, 38, 61, 0.535, 0.503, 0.211, 15.6, 0.8, -2.5, -0.1),
    ('MIN', 2022, 28, 0, 243, 181, 63, 33, 30, 18, 3, 2, 14, 43,
        63, 116, 14, 39, 41, 52, 0.652, 0.603, 0.269, 23.0, 1.1, -0.4, 0.1),
    ('MIN', 2023, 25, 0, 122, 99, 31, 19, 12, 4, 4, 1, 6, 24,
        36, 75, 9, 32, 18, 25, 0.576, 0.540, 0.333, 21.8, 0.4, -2.1, 0.0),
    ('MIN', 2024, 39, 0, 219, 138, 54, 31, 23, 11, 6, 3, 12, 29,
        52, 105, 10, 36, 24, 35, 0.573, 0.543, 0.262, 18.8, 0.7, -2.3, 0.0),
    ('BOS', 2025, 69, 6, 1118, 557, 281, 156, 125, 66, 27, 28, 46, 161,
        206, 357, 55, 127, 90, 117, 0.682, 0.654, 0.177, 19.9, 5.3, 2.4, 1.2);
