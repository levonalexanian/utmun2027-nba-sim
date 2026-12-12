-- https://www.basketball-reference.com/players/s/sharpda01.html
-- https://www.nba.com/stats/player/1630549
-- https://www.salaryswish.com/players/dayron-sharpe

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dayron-sharpe', 1630549, 'Day''Ron Sharpe', 'C', NULL,
    82, 265, '2001-11-06', 'USA', 'North Carolina', 'North Carolina',
    2021, 29, 5, '20', 6250000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 32, 8, 391, 198, 160, 81, 79, 17, 10, 15, 30, 60,
        86, 149, 2, 7, 24, 41, 0.593, 0.584, 0.217, 20.7, 1.2, -2.8, -0.1),
    ('BKN', 2022, 48, 3, 552, 227, 200, 99, 101, 37, 15, 32, 42, 89,
        93, 171, 6, 11, 35, 55, 0.581, 0.561, 0.190, 17.8, 1.6, -2.3, 0.0),
    ('BKN', 2023, 61, 1, 921, 415, 389, 161, 228, 85, 24, 44, 70, 131,
        168, 294, 4, 15, 75, 123, 0.596, 0.578, 0.197, 20.0, 2.9, 0.0, 0.5),
    ('BKN', 2024, 50, 2, 907, 397, 330, 149, 181, 91, 41, 42, 63, 113,
        165, 317, 11, 45, 56, 74, 0.568, 0.538, 0.199, 19.7, 2.7, 0.9, 0.7),
    ('BKN', 2025, 62, 7, 1160, 540, 413, 171, 242, 145, 67, 26, 106, 147,
        214, 356, 9, 39, 103, 152, 0.638, 0.614, 0.199, 20.5, 3.5, 1.4, 1.0);
