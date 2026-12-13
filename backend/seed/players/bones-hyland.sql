-- https://www.nba.com/stats/player/1630538
-- https://www.basketball-reference.com/players/h/hylanbo01.html
-- https://www.salaryswish.com/players/nahshon-bones-hyland

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bones-hyland', 1630538, 'Bones Hyland', 'PG', 'SG',
    74, 169, '2000-09-14', 'USA', 'Virginia Commonwealth', 'Virginia Commonwealth',
    2021, 26, 5, '8', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 69, 4, 1310, 698, 188, 14, 174, 191, 41, 20, 86, 153,
        230, 571, 131, 358, 107, 125, 0.558, 0.518, 0.238, 14.4, 2.4, -0.4, 0.5),
    ('TOT', 2022, 56, 1, 1085, 659, 135, 20, 115, 172, 39, 15, 82, 96,
        228, 571, 117, 315, 86, 102, 0.535, 0.502, 0.280, 14.9, 1.4, -0.8, 0.3),
    ('DEN', 2022, 42, 1, 820, 508, 86, 10, 76, 125, 28, 13, 67, 66,
        173, 434, 91, 241, 71, 82, 0.540, 0.503, 0.285, 14.5, 0.9, -0.8, 0.3),
    ('LAC', 2022, 14, 0, 265, 151, 49, 10, 39, 47, 11, 2, 15, 30,
        55, 137, 26, 74, 15, 20, 0.518, 0.496, 0.265, 16.4, 0.5, -0.9, 0.1),
    ('LAC', 2023, 37, 5, 540, 256, 55, 5, 50, 93, 26, 4, 44, 51,
        97, 251, 44, 135, 18, 23, 0.490, 0.474, 0.248, 10.8, 0, -3.6, -0.2),
    ('TOT', 2024, 24, 0, 239, 149, 25, 5, 20, 32, 18, 4, 25, 29,
        47, 118, 32, 82, 23, 26, 0.576, 0.534, 0.282, 16, 0.5, 2.7, 0.3),
    ('LAC', 2024, 20, 0, 222, 144, 24, 5, 19, 28, 18, 4, 24, 26,
        45, 115, 31, 80, 23, 26, 0.569, 0.526, 0.296, 16.4, 0.4, 3.1, 0.3),
    ('MIN', 2024, 4, 0, 17, 5, 1, 0, 1, 4, 0, 0, 1, 3,
        2, 3, 1, 2, 0, 0, 0.833, 0.833, 0.102, 11.1, 0.1, -3.2, 0),
    ('MIN', 2025, 71, 3, 1177, 604, 127, 23, 104, 188, 44, 17, 70, 120,
        212, 468, 116, 299, 64, 82, 0.599, 0.577, 0.206, 15.1, 3.1, 1.7, 1.1);
