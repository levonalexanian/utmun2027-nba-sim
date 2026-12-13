-- https://www.nba.com/stats/player/1630188
-- https://www.basketball-reference.com/players/s/smithja04.html
-- https://www.salaryswish.com/players/jalen-smith

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-smith', 1630188, 'Jalen Smith', 'C', 'PF',
    80, 244, '2000-03-16', 'USA', 'Maryland', 'Maryland',
    2020, 10, 6, '25', 9000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 51, 8, 925, 470, 307, 101, 206, 24, 15, 41, 42, 96,
        176, 350, 40, 122, 78, 102, 0.595, 0.560, 0.203, 18.4, 2.8, -0.5, 0.3),
    ('PHX', 2021, 29, 4, 382, 175, 139, 55, 84, 6, 6, 18, 22, 52,
        63, 137, 9, 39, 40, 52, 0.547, 0.493, 0.205, 15.9, 1.1, -2.3, 0),
    ('IND', 2021, 22, 4, 543, 295, 168, 46, 122, 18, 9, 23, 20, 44,
        113, 213, 31, 83, 38, 50, 0.628, 0.603, 0.201, 20.2, 1.7, 0.8, 0.4),
    ('IND', 2022, 68, 31, 1279, 642, 394, 129, 265, 66, 21, 60, 72, 153,
        242, 508, 54, 191, 104, 137, 0.565, 0.530, 0.210, 15.9, 2.3, -2.1, 0),
    ('IND', 2023, 61, 14, 1047, 601, 337, 112, 225, 63, 17, 38, 44, 124,
        234, 395, 61, 144, 72, 104, 0.682, 0.670, 0.194, 20.7, 4, 2.4, 1.2),
    ('CHI', 2024, 64, 2, 962, 524, 357, 89, 268, 65, 17, 44, 37, 95,
        190, 408, 72, 222, 72, 89, 0.586, 0.554, 0.210, 18.7, 2.9, 0.9, 0.7),
    ('CHI', 2025, 53, 21, 1095, 541, 355, 98, 257, 65, 24, 42, 53, 111,
        195, 404, 82, 220, 69, 93, 0.608, 0.584, 0.190, 16.6, 2.6, -0.7, 0.4);
