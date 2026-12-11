-- https://www.nba.com/stats/player/1630543
-- https://www.basketball-reference.com/players/j/jacksis01.html
-- https://www.salaryswish.com/players/isaiah-jackson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaiah-jackson', 1630543, 'Isaiah Jackson', 'C', NULL,
    80, 205, '2002-01-10', 'USA', 'Kentucky', 'Kentucky',
    2021, 22, 5, '23', 7600000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2021, 36, 15, 541, 297, 149, 60, 89, 10, 25, 52, 40, 92,
        116, 206, 5, 16, 60, 88, 0.607, 0.575, 0.225, 20.5, 1.4, -1.6, 0),
    ('IND', 2022, 63, 12, 1042, 455, 282, 113, 169, 51, 31, 93, 51, 154,
        179, 318, 2, 14, 95, 146, 0.595, 0.566, 0.174, 17.5, 2.7, -0.8, 0.3),
    ('IND', 2023, 60, 3, 771, 383, 238, 94, 144, 50, 34, 61, 39, 137,
        155, 233, 0, 4, 73, 102, 0.689, 0.665, 0.172, 21.5, 3.3, 1.7, 0.7),
    ('IND', 2024, 5, 1, 84, 35, 28, 11, 17, 5, 3, 8, 5, 14,
        14, 23, 0, 0, 7, 14, 0.600, 0.609, 0.176, 18.2, 0.3, 0.8, 0.1),
    ('TOT', 2025, 55, 14, 908, 370, 290, 113, 177, 52, 36, 49, 58, 147,
        151, 237, 0, 3, 68, 105, 0.653, 0.637, 0.162, 17.3, 2.6, -1.2, 0.2),
    ('IND', 2025, 38, 14, 638, 243, 211, 86, 125, 31, 26, 29, 43, 108,
        96, 165, 0, 1, 51, 74, 0.615, 0.582, 0.160, 15.2, 1.4, -2.7, -0.1),
    ('LAC', 2025, 17, 0, 270, 127, 79, 27, 52, 21, 10, 20, 15, 39,
        55, 72, 0, 2, 17, 31, 0.741, 0.764, 0.165, 22.2, 1.2, 2.6, 0.3);
