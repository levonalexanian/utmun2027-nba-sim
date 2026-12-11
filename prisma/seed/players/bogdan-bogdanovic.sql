-- https://www.nba.com/stats/player/203992
-- https://www.basketball-reference.com/players/b/bogdabo01.html
-- https://www.salaryswish.com/players/bogdan-bogdanovic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bogdan-bogdanovic', 203992, 'Bogdan Bogdanović', 'SG', NULL,
    77, 225, '1992-08-18', 'Serbia', 'Fenerbahce',
    2014, 27, 9, '7', 16020000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 63, 27, 1848, 950, 250, 29, 221, 194, 68, 14, 70, 132,
        342, 794, 169, 459, 97, 115, 0.562, 0.537, 0.216, 15.4, 3.7, 1.3, 1.5),
    ('ATL', 2022, 54, 9, 1508, 756, 165, 23, 142, 150, 43, 18, 65, 86,
        273, 611, 146, 360, 64, 77, 0.586, 0.566, 0.198, 14.2, 2.8, 0.5, 0.9),
    ('ATL', 2023, 79, 33, 2401, 1333, 272, 53, 219, 247, 96, 26, 112, 179,
        471, 1100, 240, 641, 151, 164, 0.569, 0.537, 0.223, 14.7, 3.9, 0.2, 1.4),
    ('TOT', 2024, 54, 4, 1348, 583, 159, 24, 135, 146, 41, 11, 74, 127,
        210, 492, 105, 289, 58, 66, 0.559, 0.534, 0.187, 11.1, 1.9, -2, 0),
    ('ATL', 2024, 24, 0, 598, 240, 66, 12, 54, 49, 20, 6, 37, 57,
        83, 224, 44, 146, 30, 34, 0.502, 0.469, 0.189, 7.6, -0.1, -4.7, -0.4),
    ('LAC', 2024, 30, 4, 750, 343, 93, 12, 81, 97, 21, 5, 37, 70,
        127, 268, 61, 143, 28, 32, 0.608, 0.588, 0.186, 14, 2, 0.2, 0.4),
    ('LAC', 2025, 23, 3, 452, 171, 59, 6, 53, 51, 10, 3, 27, 46,
        59, 152, 33, 95, 20, 25, 0.525, 0.497, 0.186, 8.9, 0.2, -3.1, -0.1);
