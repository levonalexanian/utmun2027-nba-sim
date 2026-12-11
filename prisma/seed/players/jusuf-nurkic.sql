-- https://www.nba.com/stats/player/203994
-- https://www.basketball-reference.com/players/n/nurkiju01.html
-- https://www.salaryswish.com/players/jusuf-nurkic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jusuf-nurkic', 203994, 'Jusuf Nurkić', 'C', NULL,
    83, 290, '1994-08-23', 'Bosnia and Herzegovina', 'Cedevita',
    2014, 16, 12, '30', 19375000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 56, 56, 1578, 842, 619, 167, 452, 157, 62, 34, 143, 189,
        321, 600, 15, 56, 185, 268, 0.586, 0.547, 0.236, 20.0, 3.6, 0.3, 0.9),
    ('POR', 2022, 52, 52, 1391, 694, 471, 114, 357, 149, 43, 44, 119, 185,
        262, 505, 43, 119, 127, 192, 0.589, 0.561, 0.221, 17.3, 2.7, 0.1, 0.7),
    ('PHX', 2023, 76, 76, 2078, 829, 837, 224, 613, 301, 81, 80, 175, 254,
        320, 627, 22, 90, 167, 261, 0.559, 0.528, 0.191, 17.4, 5.8, 1.1, 1.6),
    ('TOT', 2024, 51, 32, 1063, 453, 398, 85, 313, 115, 40, 34, 97, 130,
        168, 352, 32, 105, 85, 128, 0.555, 0.523, 0.206, 15.2, 1.5, -1.3, 0.2),
    ('PHX', 2024, 25, 23, 592, 215, 229, 46, 183, 47, 23, 16, 57, 78,
        74, 163, 19, 59, 48, 69, 0.556, 0.512, 0.187, 12.6, 0.5, -3.4, -0.2),
    ('CHA', 2024, 26, 9, 471, 238, 169, 39, 130, 68, 17, 18, 40, 52,
        94, 189, 13, 46, 37, 59, 0.554, 0.532, 0.230, 18.4, 1.0, 1.2, 0.4),
    ('UTA', 2025, 41, 36, 1083, 447, 425, 106, 319, 196, 52, 22, 101, 134,
        180, 358, 25, 71, 62, 113, 0.548, 0.538, 0.193, 16.4, 1.5, 1.1, 0.9);
