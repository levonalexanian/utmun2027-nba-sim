-- https://www.nba.com/stats/player/201572
-- https://www.basketball-reference.com/players/l/lopezbr01.html
-- https://www.salaryswish.com/players/brook-lopez

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brook-lopez', 201572, 'Brook Lopez', 'C', NULL,
    85, 282, '1988-04-01', 'USA', 'Stanford', 'Stanford',
    2008, 10, 18, '11', 8750000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 13, 11, 298, 161, 53, 19, 34, 6, 8, 15, 12, 34,
        61, 131, 19, 53, 20, 23, 0.570, 0.538, 0.219, 16, 0.7, -1.3, 0.1),
    ('MIL', 2022, 78, 78, 2373, 1239, 520, 157, 363, 99, 37, 193, 107, 203,
        477, 899, 136, 364, 149, 190, 0.630, 0.606, 0.193, 18.4, 8, 2.1, 2.5),
    ('MIL', 2023, 79, 79, 2411, 990, 409, 117, 292, 127, 43, 189, 79, 191,
        366, 755, 148, 404, 110, 134, 0.608, 0.583, 0.160, 14.8, 5.9, 1, 1.8),
    ('MIL', 2024, 80, 80, 2546, 1041, 401, 113, 288, 143, 50, 148, 84, 171,
        394, 774, 139, 373, 114, 138, 0.624, 0.599, 0.158, 14.8, 6.6, 0.8, 1.8),
    ('LAC', 2025, 75, 40, 1635, 634, 273, 47, 226, 97, 45, 87, 61, 154,
        232, 542, 114, 317, 56, 74, 0.552, 0.533, 0.172, 12.3, 2.3, -0.9, 0.5);
