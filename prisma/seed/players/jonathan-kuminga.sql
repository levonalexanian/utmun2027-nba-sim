-- https://www.nba.com/stats/player/1630228?PerMode=Totals
-- https://www.basketball-reference.com/players/k/kuminjo01.html
-- https://www.salaryswish.com/players/jonathan-kuminga

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jonathan-kuminga', 1630228, 'Jonathan Kuminga', 'PF', 'SF',
    79, 225, '2002-10-06', 'Democratic Republic of the Congo', 'NBA G League Ignite',
    2021, 7, 5, '0', 22500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 70, 12, 1185, 652, 234, 54, 180, 64, 31, 22, 74, 146,
        236, 460, 50, 149, 130, 190, 0.600, 0.567, 0.227, 15.2, 3.0, -1.5, 0.1),
    ('GSW', 2022, 67, 16, 1394, 666, 231, 70, 161, 125, 41, 31, 95, 157,
        261, 497, 54, 146, 90, 138, 0.597, 0.579, 0.196, 13.3, 2.4, -1.7, 0.1),
    ('GSW', 2023, 74, 46, 1950, 1188, 355, 92, 263, 163, 55, 36, 122, 169,
        456, 862, 53, 165, 223, 299, 0.598, 0.560, 0.241, 17.0, 4.6, -0.4, 0.8),
    ('GSW', 2024, 47, 10, 1144, 719, 217, 56, 161, 104, 38, 21, 71, 90,
        258, 568, 46, 151, 157, 235, 0.535, 0.495, 0.274, 15.7, 1.9, -0.6, 0.4),
    ('TOT', 2025, 36, 14, 830, 438, 202, 49, 153, 83, 22, 11, 67, 55,
        157, 339, 35, 105, 89, 123, 0.557, 0.515, 0.234, 14.2, 1.0, -2.0, 0.0),
    ('GSW', 2025, 20, 13, 476, 242, 117, 29, 88, 50, 8, 6, 46, 33,
        88, 194, 17, 53, 49, 66, 0.543, 0.497, 0.240, 12.5, 0.2, -3.6, -0.2),
    ('ATL', 2025, 16, 1, 354, 196, 85, 20, 65, 33, 14, 5, 21, 22,
        69, 145, 18, 52, 40, 57, 0.576, 0.538, 0.225, 16.5, 0.8, 0.1, 0.2);
