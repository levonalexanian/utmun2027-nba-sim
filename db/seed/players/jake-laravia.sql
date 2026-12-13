-- https://www.nba.com/stats/player/1631222
-- https://www.basketball-reference.com/players/l/laravja01.html
-- https://www.salaryswish.com/players/jake-laravia

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jake-laravia', 1631222, 'Jake LaRavia', 'PF', 'SF',
    79, 235, '2001-11-03', 'USA', 'Wake Forest', 'Wake Forest',
    2022, 19, 4, '12', 6000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2022, 35, 0, 414, 105, 63, 19, 44, 21, 12, 4, 18, 49,
        37, 95, 24, 71, 7, 9, 0.531, 0.516, 0.117, 6.7, 0.5, -3.5, -0.2),
    ('MEM', 2023, 35, 6, 806, 379, 128, 51, 77, 58, 29, 12, 45, 69,
        118, 303, 53, 156, 90, 109, 0.540, 0.477, 0.211, 12.6, 1, -2.5, -0.1),
    ('TOT', 2024, 66, 0, 1349, 458, 259, 90, 169, 158, 62, 23, 86, 132,
        160, 337, 60, 142, 78, 115, 0.591, 0.564, 0.144, 12.6, 2.9, 0.2, 0.8),
    ('MEM', 2024, 47, 0, 982, 343, 205, 67, 138, 133, 44, 20, 69, 92,
        118, 241, 40, 90, 67, 96, 0.605, 0.573, 0.145, 13.5, 2.4, 1.3, 0.8),
    ('SAC', 2024, 19, 0, 367, 115, 54, 23, 31, 25, 18, 3, 17, 40,
        42, 96, 20, 52, 11, 19, 0.551, 0.542, 0.142, 10.2, 0.5, -2.7, -0.1),
    ('LAL', 2025, 82, 43, 2061, 674, 326, 116, 210, 145, 104, 38, 87, 196,
        240, 523, 78, 243, 116, 152, 0.571, 0.533, 0.144, 11.9, 3.8, -1.2, 0.4);
