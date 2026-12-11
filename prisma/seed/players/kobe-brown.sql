-- https://www.nba.com/stats/player/1641738
-- https://www.basketball-reference.com/players/b/brownko01.html
-- https://www.salaryswish.com/players/kobe-brown

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kobe-brown', 1641738, 'Kobe Brown', 'PF', NULL,
    79, 250, '2000-01-01', 'USA', 'Missouri', 'Missouri',
    2023, 30, 3, '24', 2654880
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2023, 44, 0, 394, 89, 62, 20, 42, 25, 12, 6, 9, 49,
        37, 90, 14, 48, 1, 2, 0.490, 0.489, 0.111, 7.6, 0.5, -3.8, -0.2),
    ('LAC', 2024, 40, 0, 272, 77, 65, 19, 46, 24, 7, 4, 12, 23,
        33, 72, 6, 26, 5, 7, 0.513, 0.500, 0.140, 10.8, 0.5, -2.1, 0),
    ('TOT', 2025, 61, 10, 963, 353, 185, 68, 117, 80, 23, 12, 53, 69,
        127, 271, 52, 139, 47, 59, 0.594, 0.565, 0.156, 12, 1.3, -2.7, -0.2),
    ('LAC', 2025, 34, 0, 295, 100, 53, 18, 35, 27, 9, 2, 15, 16,
        33, 84, 13, 49, 21, 26, 0.524, 0.470, 0.166, 11.2, 0.3, -2.3, 0),
    ('IND', 2025, 27, 10, 668, 253, 132, 50, 82, 53, 14, 10, 38, 53,
        94, 187, 39, 90, 26, 33, 0.628, 0.607, 0.152, 12.4, 1, -2.8, -0.1);
