-- https://www.basketball-reference.com/players/d/drumman01.html
-- https://www.nba.com/stats/player/203083
-- https://www.salaryswish.com/players/andre-drummond

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'andre-drummond', 203083, 'Andre Drummond', 'C', NULL,
    83, 279, '1993-08-10', 'USA', 'Connecticut', 'Connecticut',
    2012, 9, 14, '1', 5000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 73, 36, 1437, 580, 680, 229, 451, 131, 78, 68, 115, 192,
        247, 433, 0, 3, 86, 164, 0.574, 0.570, 0.190, 21.0, 5.1, 1.3, 1.2),
    ('PHI', 2021, 49, 12, 902, 298, 433, 136, 297, 97, 56, 45, 79, 121,
        128, 238, 0, 2, 42, 82, 0.544, 0.538, 0.176, 19.3, 2.9, 1.3, 0.7),
    ('BKN', 2021, 24, 24, 535, 282, 247, 93, 154, 34, 22, 23, 36, 71,
        119, 195, 0, 1, 44, 82, 0.610, 0.610, 0.215, 23.8, 2.2, 1.2, 0.4),
    ('CHI', 2022, 67, 0, 849, 399, 444, 138, 306, 33, 45, 27, 75, 117,
        166, 274, 0, 3, 67, 125, 0.606, 0.606, 0.210, 20.8, 2.8, -0.8, 0.3),
    ('CHI', 2023, 79, 10, 1351, 663, 708, 265, 443, 37, 73, 48, 81, 140,
        267, 480, 0, 3, 129, 218, 0.576, 0.556, 0.213, 23.0, 4.9, 0.1, 0.7),
    ('PHI', 2024, 40, 23, 751, 293, 310, 109, 201, 34, 39, 18, 55, 94,
        117, 234, 3, 20, 56, 90, 0.535, 0.506, 0.191, 16.0, 1.2, -3.2, -0.2),
    ('PHI', 2025, 63, 25, 1231, 403, 532, 200, 332, 80, 38, 49, 61, 125,
        159, 337, 32, 90, 53, 84, 0.539, 0.519, 0.149, 16.4, 3.4, -0.6, 0.4);
