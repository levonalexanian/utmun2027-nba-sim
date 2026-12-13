-- https://www.nba.com/stats/player/1630245
-- https://www.basketball-reference.com/players/d/dosunay01.html
-- https://www.salaryswish.com/players/ayo-dosunmu

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ayo-dosunmu', 1630245, 'Ayo Dosunmu', 'SG', NULL,
    76, 201, '2000-01-17', 'USA', 'Illinois', 'Illinois',
    2021, 38, 5, '13', 7518518
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 77, 40, 2110, 679, 214, 27, 187, 256, 60, 29, 108, 182,
        278, 535, 70, 186, 53, 78, 0.596, 0.585, 0.141, 11.2, 3, -2, 0),
    ('CHI', 2022, 80, 51, 2098, 687, 220, 45, 175, 206, 62, 26, 99, 182,
        281, 570, 59, 189, 66, 82, 0.567, 0.545, 0.149, 10.2, 2.9, -2.5, -0.2),
    ('CHI', 2023, 76, 37, 2212, 924, 216, 54, 162, 242, 68, 36, 103, 166,
        360, 719, 119, 295, 85, 105, 0.604, 0.583, 0.172, 13.4, 4.1, -0.8, 0.7),
    ('CHI', 2024, 46, 26, 1394, 566, 161, 26, 135, 208, 43, 18, 69, 105,
        221, 449, 62, 189, 62, 79, 0.585, 0.561, 0.166, 12.8, 2.5, -1.6, 0.1),
    ('TOT', 2025, 69, 19, 1881, 1022, 237, 47, 190, 249, 58, 18, 96, 130,
        386, 747, 123, 280, 127, 145, 0.630, 0.599, 0.202, 16.5, 4.9, 1, 1.4),
    ('CHI', 2025, 45, 10, 1187, 677, 136, 33, 103, 164, 34, 12, 61, 78,
        250, 486, 87, 193, 90, 105, 0.636, 0.604, 0.208, 17, 3, 0.8, 0.8),
    ('MIN', 2025, 24, 9, 694, 345, 101, 14, 87, 85, 24, 6, 35, 52,
        136, 261, 36, 87, 37, 40, 0.619, 0.590, 0.190, 15.6, 1.9, 1.5, 0.6);
