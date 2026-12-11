-- https://www.nba.com/stats/player/1641763
-- https://www.basketball-reference.com/players/p/phillju01.html
-- https://www.salaryswish.com/players/julian-phillips

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'julian-phillips', 1641763, 'Julian Phillips', 'SF', NULL,
    78, 201, '2003-11-05', 'USA', 'Tennessee', 'Tennessee',
    2023, 35, 3, '4', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2023, 40, 0, 323, 89, 36, 12, 24, 13, 7, 7, 10, 40,
        32, 77, 12, 38, 13, 19, 0.521, 0.494, 0.130, 7, 0.2, -5.3, -0.3),
    ('CHI', 2024, 79, 5, 1123, 366, 169, 67, 102, 39, 38, 20, 27, 108,
        128, 287, 50, 153, 60, 76, 0.571, 0.533, 0.129, 10.2, 1.9, -3, -0.3),
    ('TOT', 2025, 48, 2, 428, 140, 49, 23, 26, 10, 22, 7, 11, 43,
        51, 121, 20, 65, 18, 23, 0.534, 0.504, 0.139, 9.3, 0.5, -3.6, -0.2),
    ('CHI', 2025, 35, 2, 334, 99, 44, 22, 22, 7, 17, 6, 7, 33,
        37, 88, 16, 49, 9, 11, 0.533, 0.511, 0.125, 9.3, 0.4, -2.9, -0.1),
    ('MIN', 2025, 13, 0, 94, 41, 5, 1, 4, 3, 5, 1, 4, 10,
        14, 33, 4, 16, 9, 12, 0.536, 0.485, 0.190, 9.2, 0.1, -6, -0.1);
