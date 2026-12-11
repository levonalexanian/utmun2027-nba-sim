-- https://www.basketball-reference.com/players/a/alvarjo01.html
-- https://www.nba.com/stats/player/1630631
-- https://www.salaryswish.com/players/jose-alvarado

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jose-alvarado', 1630631, 'Jose Alvarado', 'PG', NULL,
    72, 179, '1998-04-12', 'USA', 'Georgia Tech', 'Georgia Tech',
    NULL, NULL, 5, '5', 4500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 54, 1, 834, 330, 100, 25, 75, 152, 71, 7, 40, 73,
        131, 294, 32, 110, 36, 53, 0.520, 0.500, 0.184, 16.4, 2.1, 1.9, 0.8),
    ('NOP', 2022, 61, 10, 1310, 550, 141, 28, 113, 186, 67, 10, 81, 125,
        201, 489, 83, 247, 65, 80, 0.525, 0.496, 0.198, 11.8, 1.8, -1.2, 0.3),
    ('NOP', 2023, 56, 0, 1028, 397, 128, 25, 103, 117, 59, 15, 40, 89,
        142, 345, 78, 207, 35, 52, 0.540, 0.525, 0.173, 12.5, 2.1, -0.1, 0.5),
    ('NOP', 2024, 56, 23, 1366, 579, 136, 27, 109, 259, 74, 14, 86, 91,
        204, 521, 111, 309, 60, 74, 0.523, 0.498, 0.198, 13.4, 1.2, -1.4, 0.2),
    ('TOT', 2025, 69, 3, 1370, 510, 171, 26, 145, 234, 66, 8, 77, 129,
        187, 449, 101, 287, 35, 46, 0.543, 0.529, 0.168, 12.1, 2.2, -1.0, 0.3),
    ('NOP', 2025, 41, 0, 896, 324, 114, 16, 98, 128, 37, 4, 47, 80,
        117, 280, 70, 193, 20, 24, 0.558, 0.543, 0.157, 11.1, 1.0, -2.0, 0.0),
    ('NYK', 2025, 28, 3, 474, 186, 57, 10, 47, 106, 29, 4, 30, 49,
        70, 169, 31, 94, 15, 22, 0.520, 0.506, 0.189, 14.0, 1.2, 0.9, 0.4);
