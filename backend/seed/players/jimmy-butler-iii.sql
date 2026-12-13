-- https://www.nba.com/stats/player/202710
-- https://www.basketball-reference.com/players/b/butleji01.html
-- https://www.salaryswish.com/players/jimmy-butler

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jimmy-butler-iii', 202710, 'Jimmy Butler III', 'SF', 'SG',
    78, 230, '1989-09-14', 'USA', 'Marquette', 'Marquette',
    2011, 30, 15, '10', 54126450
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 57, 57, 1931, 1219, 336, 102, 234, 312, 94, 27, 121, 88,
        398, 829, 27, 116, 396, 455, 0.592, 0.496, 0.265, 23.6, 9.2, 6.3, 4),
    ('MIA', 2022, 64, 64, 2138, 1466, 375, 141, 234, 340, 117, 21, 101, 80,
        479, 888, 36, 103, 472, 555, 0.647, 0.560, 0.256, 27.6, 12.3, 8.7, 5.8),
    ('MIA', 2023, 60, 60, 2042, 1246, 318, 105, 213, 298, 79, 17, 102, 68,
        396, 793, 60, 145, 394, 459, 0.626, 0.537, 0.240, 22, 9.1, 4.6, 3.4),
    ('TOT', 2024, 55, 55, 1746, 964, 296, 125, 171, 298, 77, 18, 74, 52,
        301, 597, 32, 104, 330, 392, 0.626, 0.531, 0.208, 22.4, 8.7, 4.9, 3),
    ('GSW', 2024, 30, 30, 980, 538, 165, 70, 95, 178, 50, 8, 44, 29,
        159, 334, 19, 68, 201, 231, 0.617, 0.504, 0.206, 22.2, 4.9, 5, 1.7),
    ('MIA', 2024, 25, 25, 766, 426, 131, 55, 76, 120, 27, 10, 30, 23,
        142, 263, 13, 36, 129, 161, 0.638, 0.565, 0.211, 22.8, 3.7, 4.8, 1.3),
    ('GSW', 2025, 38, 38, 1182, 760, 211, 88, 123, 185, 55, 8, 60, 46,
        240, 462, 32, 85, 248, 287, 0.646, 0.554, 0.233, 23.5, 5.7, 5.5, 2.3);
