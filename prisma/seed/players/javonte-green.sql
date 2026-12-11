-- https://www.nba.com/stats/player/1629750
-- https://www.basketball-reference.com/players/g/greenja02.html
-- https://www.salaryswish.com/players/javonte-green

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'javonte-green', 1629750, 'Javonte Green', 'SG', 'SF',
    77, 205, '1993-07-23', 'USA', 'Radford', 'Ratiopharm Ulm',
    NULL, NULL, 7, '31', 2874436
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 65, 45, 1519, 468, 276, 91, 185, 60, 67, 32, 30, 132,
        176, 325, 36, 101, 80, 96, 0.637, 0.597, 0.115, 14, 4.4, 0.1, 0.8),
    ('CHI', 2022, 32, 1, 480, 165, 88, 27, 61, 23, 24, 21, 20, 52,
        61, 108, 13, 35, 30, 45, 0.646, 0.625, 0.136, 14.5, 1.4, 1.4, 0.4),
    ('CHI', 2023, 9, 5, 230, 110, 67, 20, 47, 5, 10, 8, 7, 19,
        45, 75, 10, 27, 10, 13, 0.681, 0.667, 0.167, 20.2, 0.9, 2, 0.2),
    ('TOT', 2024, 68, 19, 1258, 347, 218, 59, 159, 56, 65, 31, 32, 98,
        123, 287, 46, 141, 55, 76, 0.541, 0.509, 0.118, 10.7, 1.6, -2.3, -0.1),
    ('NOP', 2024, 50, 18, 1092, 288, 178, 49, 129, 45, 55, 30, 28, 77,
        100, 224, 38, 108, 50, 66, 0.569, 0.531, 0.109, 10.8, 1.4, -2.2, 0),
    ('CLE', 2024, 18, 1, 166, 59, 40, 10, 30, 11, 10, 1, 4, 21,
        23, 63, 8, 33, 5, 10, 0.438, 0.429, 0.182, 10.2, 0.2, -3.1, 0),
    ('DET', 2025, 82, 6, 1446, 569, 230, 62, 168, 56, 102, 25, 45, 107,
        185, 414, 94, 247, 105, 125, 0.607, 0.560, 0.148, 14.1, 4.7, 2.1, 1.5);
