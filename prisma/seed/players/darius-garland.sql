-- https://www.nba.com/stats/player/1629636
-- https://www.basketball-reference.com/players/g/garlada01.html
-- https://www.salaryswish.com/players/darius-garland

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'darius-garland', 1629636, 'Darius Garland', 'PG', NULL,
    73, 192, '2000-01-26', 'USA', 'Vanderbilt', 'Vanderbilt',
    2019, 5, 7, '10', 39446090
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 68, 68, 2430, 1473, 224, 39, 185, 583, 89, 7, 248, 115,
        542, 1173, 174, 454, 215, 241, 0.576, 0.536, 0.278, 19, 6.3, 2.6, 2.8),
    ('CLE', 2022, 69, 69, 2447, 1490, 185, 28, 157, 538, 85, 9, 199, 148,
        522, 1129, 169, 412, 277, 321, 0.587, 0.537, 0.269, 18.8, 7.6, 2.4, 2.7),
    ('CLE', 2023, 57, 57, 1901, 1028, 152, 30, 122, 373, 74, 7, 176, 95,
        375, 841, 132, 356, 146, 175, 0.560, 0.524, 0.253, 14.5, 2.7, -1, 0.5),
    ('CLE', 2024, 75, 75, 2301, 1544, 214, 47, 167, 506, 91, 11, 189, 143,
        554, 1174, 212, 529, 224, 255, 0.600, 0.562, 0.272, 19.9, 8.1, 3.1, 3),
    ('TOT', 2025, 45, 43, 1344, 845, 107, 18, 89, 301, 43, 8, 130, 84,
        309, 672, 122, 308, 105, 122, 0.582, 0.551, 0.274, 17.1, 2.6, -0.2, 0.6),
    ('CLE', 2025, 26, 26, 792, 467, 63, 12, 51, 180, 21, 3, 73, 48,
        170, 377, 59, 164, 68, 79, 0.567, 0.529, 0.258, 15.6, 1.4, -1.6, 0.1),
    ('LAC', 2025, 19, 17, 552, 378, 44, 6, 38, 121, 22, 5, 57, 36,
        139, 295, 63, 144, 37, 43, 0.602, 0.578, 0.298, 19.4, 1.2, 1.8, 0.5);
