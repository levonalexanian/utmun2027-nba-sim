-- https://www.nba.com/stats/player/1630249
-- https://www.basketball-reference.com/players/k/krejcvi01.html
-- https://www.salaryswish.com/players/vit-krejci

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'vit-krejci', 1630249, 'Vít Krejčí', 'PG', 'SG',
    80, 195, '2000-06-19', 'Czech Republic', 'Zaragoza',
    2020, 37, 5, '27', 2349578
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 30, 8, 690, 187, 101, 18, 83, 57, 19, 8, 29, 65,
        68, 167, 32, 98, 19, 22, 0.529, 0.503, 0.129, 8.5, 0.6, -5.3, -0.6),
    ('ATL', 2022, 29, 0, 165, 36, 26, 6, 20, 17, 5, 1, 5, 17,
        15, 37, 5, 21, 1, 2, 0.475, 0.473, 0.109, 7.7, 0.1, -3.6, -0.1),
    ('ATL', 2023, 22, 14, 541, 135, 52, 11, 41, 50, 13, 6, 20, 48,
        51, 104, 28, 68, 5, 6, 0.633, 0.625, 0.098, 8.4, 0.6, -3.7, -0.2),
    ('ATL', 2024, 57, 16, 1153, 412, 156, 22, 134, 147, 36, 26, 50, 105,
        145, 292, 90, 206, 32, 45, 0.661, 0.651, 0.129, 12.7, 2.6, 0.7, 0.8),
    ('TOT', 2025, 65, 8, 1392, 550, 148, 31, 117, 100, 47, 18, 41, 138,
        192, 429, 128, 328, 38, 51, 0.609, 0.597, 0.146, 11.1, 2.9, -1.6, 0.1),
    ('ATL', 2025, 46, 8, 1028, 414, 97, 19, 78, 68, 37, 13, 30, 108,
        143, 308, 101, 239, 27, 36, 0.639, 0.628, 0.143, 11.3, 2.2, -1.3, 0.2),
    ('POR', 2025, 19, 0, 364, 136, 51, 12, 39, 32, 10, 5, 11, 30,
        49, 121, 27, 89, 11, 15, 0.533, 0.517, 0.155, 10.5, 0.7, -2.4, 0.0);
