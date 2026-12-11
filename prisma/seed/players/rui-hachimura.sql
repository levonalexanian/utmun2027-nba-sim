-- https://www.nba.com/stats/player/1629060
-- https://www.basketball-reference.com/players/h/hachiru01.html
-- https://www.salaryswish.com/players/rui-hachimura

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'rui-hachimura', 1629060, 'Rui Hachimura', 'PF', NULL,
    80, 230, '1998-02-08', 'Japan', 'Gonzaga', 'Gonzaga',
    2019, 9, 7, '28', 18259259
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 42, 13, 943, 475, 160, 25, 135, 48, 23, 9, 33, 53,
        187, 381, 55, 123, 46, 66, 0.579, 0.563, 0.209, 14.9, 1.4, -1.4, 0.1),
    ('TOT', 2022, 63, 9, 1466, 707, 283, 53, 230, 58, 19, 26, 53, 72,
        284, 584, 51, 160, 88, 119, 0.556, 0.530, 0.202, 13.2, 1.8, -2.2, -0.1),
    ('LAL', 2022, 33, 9, 738, 317, 155, 34, 121, 23, 8, 14, 17, 33,
        126, 260, 21, 71, 44, 61, 0.553, 0.525, 0.174, 12.7, 1.2, -1.9, 0),
    ('WAS', 2022, 30, 0, 728, 390, 128, 19, 109, 35, 11, 12, 36, 39,
        158, 324, 30, 89, 44, 58, 0.558, 0.534, 0.230, 13.6, 0.6, -2.6, -0.1),
    ('LAL', 2023, 68, 39, 1826, 923, 294, 58, 236, 81, 41, 25, 46, 101,
        363, 676, 98, 232, 99, 134, 0.628, 0.609, 0.185, 15, 4.1, -0.9, 0.5),
    ('LAL', 2024, 59, 57, 1869, 775, 295, 79, 216, 83, 45, 26, 49, 105,
        293, 576, 102, 247, 87, 113, 0.619, 0.597, 0.158, 13.6, 4.3, -0.7, 0.6),
    ('LAL', 2025, 68, 41, 1927, 780, 226, 41, 185, 57, 39, 21, 42, 110,
        307, 597, 116, 262, 50, 72, 0.620, 0.611, 0.152, 11.6, 3.2, -2.2, -0.1);
