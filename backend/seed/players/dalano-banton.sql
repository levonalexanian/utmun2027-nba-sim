-- https://www.basketball-reference.com/players/b/bantoda01.html
-- https://www.nba.com/stats/player/1630625
-- https://www.salaryswish.com/players/dalano-banton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dalano-banton', 1630625, 'Dalano Banton', 'PG', NULL,
    80, 203, '1999-11-07', 'Canada', 'Nebraska', 'Nebraska',
    2021, 46, 5, '45', 311219
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 64, 1, 696, 205, 124, 38, 86, 99, 28, 10, 53, 68,
        83, 202, 13, 51, 26, 44, 0.463, 0.443, 0.169, 10.0, 0.4, -3.1, -0.2),
    ('TOR', 2022, 31, 2, 279, 142, 45, 11, 34, 36, 13, 13, 18, 34,
        55, 130, 15, 51, 17, 24, 0.505, 0.481, 0.242, 14.9, 0.4, -0.5, 0.1),
    ('TOT', 2023, 54, 9, 1047, 557, 178, 41, 137, 127, 33, 20, 77, 64,
        202, 500, 59, 199, 94, 120, 0.504, 0.463, 0.257, 13.3, 0.5, -1.3, 0.2),
    ('BOS', 2023, 24, 1, 171, 56, 35, 12, 23, 19, 5, 3, 10, 20,
        19, 51, 2, 16, 16, 20, 0.468, 0.392, 0.178, 9.9, 0.2, -4.1, -0.1),
    ('POR', 2023, 30, 8, 876, 501, 143, 29, 114, 108, 28, 17, 67, 44,
        183, 449, 57, 183, 78, 100, 0.508, 0.471, 0.272, 14.0, 0.3, -0.8, 0.3),
    ('POR', 2024, 67, 7, 1120, 559, 135, 30, 105, 160, 43, 34, 86, 58,
        198, 507, 72, 222, 91, 125, 0.497, 0.462, 0.241, 12.9, 0.8, -0.8, 0.3),
    ('TOT', 2025, 6, 0, 62, 12, 5, 2, 3, 11, 2, 5, 8, 3,
        4, 12, 0, 1, 4, 4, 0.436, 0.333, 0.153, 7.0, -0.1, -4.0, 0.0),
    ('LAC', 2025, 2, 0, 10, 6, 1, 1, 0, 2, 1, 0, 1, 0,
        3, 4, 0, 0, 0, 0, 0.750, 0.750, 0.222, 27.8, 0.0, 12.5, 0.0),
    ('BOS', 2025, 4, 0, 52, 6, 4, 1, 3, 9, 1, 5, 7, 3,
        1, 8, 0, 1, 4, 4, 0.307, 0.125, 0.140, 3.0, -0.1, -7.1, -0.1);
