-- https://www.nba.com/stats/player/1629622
-- https://www.basketball-reference.com/players/s/strusma01.html
-- https://www.salaryswish.com/players/max-strus

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'max-strus', 1629622, 'Max Strus', 'SF', NULL,
    77, 215, '1996-03-28', 'USA', 'DePaul', 'DePaul',
    NULL, NULL, 7, '2', 15936452
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 68, 16, 1587, 721, 202, 24, 178, 92, 28, 16, 57, 116,
        249, 564, 181, 442, 42, 53, 0.614, 0.602, 0.181, 12.7, 3.6, 0.9, 1.2),
    ('MIA', 2022, 80, 33, 2272, 923, 258, 49, 209, 171, 42, 12, 70, 166,
        324, 790, 197, 563, 78, 89, 0.557, 0.535, 0.176, 10.8, 3.4, -1.7, 0.2),
    ('CLE', 2023, 70, 70, 2239, 853, 338, 66, 272, 283, 64, 29, 112, 170,
        304, 728, 168, 479, 77, 97, 0.553, 0.533, 0.174, 11.7, 3.9, -0.6, 0.8),
    ('CLE', 2024, 50, 37, 1273, 471, 217, 53, 164, 158, 26, 12, 54, 104,
        165, 373, 113, 293, 28, 34, 0.607, 0.594, 0.147, 12.6, 3.4, 1.3, 1.1),
    ('CLE', 2025, 12, 5, 288, 134, 65, 9, 56, 24, 3, 0, 9, 34,
        47, 106, 33, 82, 7, 9, 0.609, 0.599, 0.174, 12.8, 0.7, -1.2, 0.1);
