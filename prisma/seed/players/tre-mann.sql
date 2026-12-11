-- https://www.nba.com/stats/player/1630544?PerMode=Totals
-- https://www.basketball-reference.com/players/m/manntr01.html
-- https://www.salaryswish.com/players/tre-mann

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tre-mann', 1630544, 'Tre Mann', 'PG', NULL,
    76, 178, '2001-02-03', 'USA', 'Florida', 'Florida',
    2021, 18, 5, '23', 8000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 60, 26, 1367, 625, 171, 25, 146, 91, 47, 12, 71, 102,
        231, 588, 98, 272, 65, 82, 0.501, 0.476, 0.220, 10.2, 0.1, -4.4, -0.8),
    ('OKC', 2022, 67, 5, 1183, 517, 155, 27, 128, 120, 40, 11, 62, 99,
        197, 501, 81, 257, 42, 55, 0.492, 0.474, 0.207, 10.0, 0.5, -3.9, -0.6),
    ('TOT', 2023, 41, 28, 987, 382, 149, 20, 129, 165, 51, 3, 65, 48,
        145, 316, 47, 126, 45, 59, 0.559, 0.533, 0.182, 13.7, 1.2, -1.3, 0.2),
    ('OKC', 2023, 13, 0, 119, 49, 24, 4, 20, 20, 3, 0, 9, 3,
        20, 40, 8, 19, 1, 1, 0.606, 0.600, 0.180, 14.2, 0.3, 0.1, 0.1),
    ('CHA', 2023, 28, 28, 868, 333, 125, 16, 109, 145, 48, 3, 56, 45,
        125, 276, 39, 107, 44, 58, 0.552, 0.524, 0.182, 13.7, 0.9, -1.5, 0.1),
    ('CHA', 2024, 13, 0, 319, 183, 38, 12, 26, 39, 7, 4, 25, 24,
        70, 161, 24, 60, 19, 21, 0.537, 0.509, 0.260, 13.3, 0.1, -2.4, 0.0),
    ('CHA', 2025, 53, 1, 668, 291, 92, 20, 72, 86, 25, 5, 54, 69,
        109, 303, 50, 155, 23, 27, 0.462, 0.442, 0.233, 8.3, 0.0, -5.3, -0.5);
