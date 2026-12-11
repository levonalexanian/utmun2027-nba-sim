-- https://www.nba.com/stats/player/1629723
-- https://www.basketball-reference.com/players/k/konchjo01.html
-- https://www.salaryswish.com/players/john-konchar

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'john-konchar', 1629723, 'John Konchar', 'SG', NULL,
    77, 210, '1996-03-22', 'USA', 'Indiana-Purdue Fort Wayne', 'Indiana-Purdue Fort Wayne',
    NULL, NULL, 7, '55', 6165000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 72, 7, 1292, 349, 329, 87, 242, 109, 45, 22, 29, 90,
        135, 262, 52, 126, 27, 49, 0.615, 0.615, 0.099, 14.0, 4.2, 1.5, 1.2),
    ('MEM', 2022, 72, 23, 1494, 364, 310, 64, 246, 100, 77, 25, 37, 112,
        138, 320, 60, 177, 28, 36, 0.542, 0.525, 0.104, 10.8, 3.5, 0.5, 0.9),
    ('MEM', 2023, 55, 23, 1174, 235, 257, 72, 185, 110, 51, 51, 46, 76,
        88, 208, 38, 120, 21, 25, 0.537, 0.514, 0.097, 11.4, 2.2, -0.4, 0.5),
    ('MEM', 2024, 46, 4, 558, 112, 151, 37, 114, 42, 30, 14, 16, 32,
        41, 91, 23, 62, 7, 8, 0.592, 0.577, 0.080, 12.1, 1.5, 1.7, 0.5),
    ('TOT', 2025, 56, 8, 1115, 248, 240, 74, 166, 118, 83, 38, 35, 79,
        94, 199, 28, 99, 32, 44, 0.568, 0.543, 0.094, 13.6, 2.4, 0.9, 0.8),
    ('MEM', 2025, 30, 1, 435, 95, 92, 20, 72, 40, 31, 13, 14, 30,
        37, 71, 13, 39, 8, 13, 0.619, 0.613, 0.087, 12.9, 1.0, 2.3, 0.5),
    ('UTA', 2025, 26, 7, 680, 153, 148, 54, 94, 78, 52, 25, 21, 49,
        57, 128, 15, 60, 24, 31, 0.540, 0.504, 0.098, 14.0, 1.4, 0.0, 0.3);
