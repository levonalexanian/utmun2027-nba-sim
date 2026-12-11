-- https://www.nba.com/stats/player/203967
-- https://www.basketball-reference.com/players/s/saricda01.html
-- https://www.salaryswish.com/players/dario-saric
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'dario-saric', 203967, 'Dario Šarić', 'C', 'PF',
    82, 225, '1994-04-08', 'Croatia', NULL, 'Anadolu Efes',
    2014, 12, 10, 5426400
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 57, 12, 806, 362, 207, 53, 154, 74, 20, 7, 55, 99,
        127, 277, 45, 115, 63, 76, 0.5830, 0.5397, 0.192, 13.5, 1.7, -1.4, 0.1),
    ('OKC', 2022, 20, 0, 273, 147, 65, 14, 51, 17, 7, 2, 19, 30,
        51, 99, 18, 46, 27, 32, 0.6500, 0.6061, 0.202, 15.9, 0.7, -0.2, 0.1),
    ('PHX', 2022, 37, 12, 533, 215, 142, 39, 103, 57, 13, 5, 36, 69,
        76, 178, 27, 69, 36, 44, 0.5447, 0.5028, 0.187, 12.3, 0.9, -2, 0),
    ('GSW', 2023, 64, 9, 1098, 515, 283, 73, 210, 144, 31, 10, 78, 112,
        181, 388, 74, 197, 79, 93, 0.6003, 0.5619, 0.195, 15.3, 2.8, 1, 0.9),
    ('DEN', 2024, 16, 4, 210, 56, 50, 14, 36, 23, 7, 1, 15, 19,
        21, 58, 7, 26, 7, 10, 0.4487, 0.4224, 0.156, 7.7, 0, -4.8, -0.1),
    ('SAC', 2025, 5, 0, 41, 5, 6, 1, 5, 2, 0, 0, 2, 3,
        1, 6, 1, 3, 2, 2, 0.3634, 0.2500, 0.092, 0.6, -0.1, -9, -0.1);
