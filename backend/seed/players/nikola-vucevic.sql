-- https://www.basketball-reference.com/players/v/vucevni01.html
-- https://www.nba.com/stats/player/202696
-- https://www.salaryswish.com/players/nikola-vucevic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nikola-vucevic', 202696, 'Nikola Vučević', 'C', NULL,
    81, 265, '1990-10-24', 'Montenegro', 'USC', 'Budućnost VOLI',
    2011, 16, 15, '4', 21481481
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 73, 73, 2418, 1288, 804, 142, 662, 236, 70, 71, 136, 181,
        546, 1154, 104, 331, 92, 121, 0.533, 0.518, 0.245, 18.2, 4.5, 0.9, 1.8),
    ('CHI', 2022, 82, 82, 2746, 1447, 903, 159, 744, 265, 60, 57, 139, 179,
        597, 1148, 121, 347, 132, 158, 0.594, 0.573, 0.219, 19.1, 8.3, 2.7, 3.2),
    ('CHI', 2023, 76, 74, 2610, 1370, 801, 210, 591, 254, 50, 60, 120, 190,
        586, 1211, 92, 313, 106, 129, 0.540, 0.522, 0.233, 17.7, 5.4, 0.1, 1.4),
    ('CHI', 2024, 73, 72, 2278, 1349, 735, 178, 557, 256, 61, 52, 119, 163,
        550, 1038, 129, 321, 120, 149, 0.611, 0.592, 0.224, 20.3, 7.3, 2.6, 2.7),
    ('TOT', 2025, 64, 49, 1818, 965, 537, 125, 412, 213, 39, 41, 85, 127,
        394, 799, 100, 271, 77, 93, 0.574, 0.556, 0.214, 17.7, 4.4, 1.5, 1.6),
    ('CHI', 2025, 48, 48, 1480, 810, 431, 100, 331, 181, 32, 31, 69, 97,
        333, 660, 82, 218, 62, 74, 0.585, 0.567, 0.215, 18.2, 3.5, 1.8, 1.4),
    ('BOS', 2025, 16, 1, 338, 155, 106, 25, 81, 32, 7, 10, 16, 30,
        61, 139, 18, 53, 15, 19, 0.526, 0.504, 0.210, 15.8, 0.9, 0.2, 0.2);
