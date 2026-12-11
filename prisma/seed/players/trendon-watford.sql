-- https://www.basketball-reference.com/players/w/watfotr01.html
-- https://www.nba.com/stats/player/1630570
-- https://www.salaryswish.com/players/trendon-watford

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'trendon-watford', 1630570, 'Trendon Watford', 'PF', 'SF',
    80, 245, '2000-11-09', 'USA', 'LSU', 'LSU',
    NULL, NULL, 5, '12', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 48, 10, 869, 364, 199, 57, 142, 81, 25, 28, 44, 116,
        142, 267, 9, 38, 71, 94, 0.590, 0.549, 0.176, 15.8, 1.9, -1.7, 0.1),
    ('POR', 2022, 62, 12, 1182, 459, 238, 42, 196, 130, 32, 12, 71, 118,
        181, 323, 25, 64, 72, 100, 0.625, 0.599, 0.161, 13.6, 2.1, -1.8, 0.1),
    ('BKN', 2023, 63, 2, 856, 432, 194, 52, 142, 81, 23, 19, 63, 106,
        164, 311, 27, 68, 77, 97, 0.611, 0.571, 0.211, 15.7, 1.8, -0.5, 0.3),
    ('BKN', 2024, 44, 6, 913, 450, 160, 37, 123, 115, 27, 12, 83, 95,
        164, 350, 29, 88, 93, 122, 0.557, 0.510, 0.233, 13.0, 0.7, -3.1, -0.3),
    ('PHI', 2025, 53, 7, 864, 346, 175, 38, 137, 132, 16, 22, 64, 107,
        138, 268, 10, 50, 60, 77, 0.573, 0.534, 0.179, 13.1, 1.4, -1.9, 0.0);
