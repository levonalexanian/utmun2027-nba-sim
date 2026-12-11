-- https://www.nba.com/stats/player/1629661
-- https://www.basketball-reference.com/players/j/johnsca02.html
-- https://www.salaryswish.com/players/cameron-johnson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cameron-johnson', 1629661, 'Cameron Johnson', 'SF', 'PF',
    80, 210, '1996-03-03', 'USA', 'North Carolina', 'North Carolina',
    2019, 11, 7, '23', 20543478
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 66, 16, 1730, 822, 273, 42, 231, 99, 57, 16, 47, 113,
        279, 607, 166, 391, 98, 114, 0.625, 0.596, 0.175, 15.2, 5.6, 2.7, 2.1),
    ('TOT', 2022, 42, 41, 1200, 650, 185, 34, 151, 78, 50, 14, 37, 83,
        223, 474, 103, 255, 101, 120, 0.617, 0.579, 0.206, 17.1, 3.5, 2.6, 1.4),
    ('PHX', 2022, 17, 16, 429, 236, 65, 14, 51, 26, 15, 6, 10, 29,
        82, 173, 45, 99, 27, 33, 0.629, 0.604, 0.196, 17.4, 1.4, 3.8, 0.6),
    ('BKN', 2022, 25, 25, 770, 414, 120, 20, 100, 52, 35, 8, 27, 54,
        141, 301, 58, 156, 74, 87, 0.610, 0.565, 0.211, 16.9, 2.1, 2.0, 0.8),
    ('BKN', 2023, 58, 47, 1599, 776, 251, 55, 196, 138, 49, 15, 57, 105,
        276, 619, 138, 353, 86, 109, 0.582, 0.557, 0.196, 14.5, 3.3, 0.4, 1.0),
    ('BKN', 2024, 57, 57, 1800, 1070, 247, 54, 193, 194, 53, 25, 99, 104,
        355, 747, 159, 408, 201, 225, 0.632, 0.582, 0.229, 18.2, 5.1, 3.1, 2.3),
    ('DEN', 2025, 54, 54, 1647, 660, 206, 43, 163, 132, 40, 21, 47, 125,
        228, 475, 110, 256, 94, 112, 0.629, 0.596, 0.151, 12.8, 3.7, -0.6, 0.6);
