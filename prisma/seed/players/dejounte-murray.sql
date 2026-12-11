-- https://www.nba.com/stats/player/1627749
-- https://www.basketball-reference.com/players/m/murrade01.html
-- https://www.salaryswish.com/players/dejounte-murray

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dejounte-murray', 1627749, 'Dejounte Murray', 'PG', 'SG',
    76, 180, '1996-09-19', 'USA', 'Washington', 'Washington',
    2016, 29, 9, '5', 26783600
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 68, 68, 2366, 1438, 563, 80, 483, 627, 138, 23, 180, 138,
        573, 1241, 96, 294, 196, 247, 0.533, 0.500, 0.273, 22.3, 7.3, 5.4, 4.4),
    ('ATL', 2022, 74, 74, 2693, 1515, 389, 53, 336, 448, 112, 19, 160, 106,
        612, 1319, 133, 387, 158, 190, 0.540, 0.514, 0.244, 17, 4.7, 1, 2.1),
    ('ATL', 2023, 78, 78, 2783, 1753, 416, 62, 354, 502, 111, 24, 201, 138,
        672, 1463, 201, 554, 208, 262, 0.555, 0.528, 0.266, 17.7, 4.9, 1.7, 2.6),
    ('NOP', 2024, 31, 31, 1012, 542, 200, 17, 183, 228, 63, 12, 106, 61,
        194, 494, 52, 174, 102, 124, 0.494, 0.445, 0.273, 15.4, 0.2, -1.6, 0.1),
    ('NOP', 2025, 14, 14, 389, 234, 75, 4, 71, 89, 23, 3, 47, 33,
        88, 182, 19, 62, 39, 45, 0.580, 0.536, 0.266, 18.1, 0.6, 1.4, 0.3);
