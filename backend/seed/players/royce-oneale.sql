-- https://www.nba.com/stats/player/1626220
-- https://www.basketball-reference.com/players/o/onealro01.html
-- https://www.salaryswish.com/players/royce-oneale

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'royce-oneale', 1626220, 'Royce O''Neale', 'SF', 'PF',
    78, 226, '1993-06-05', 'USA', 'Baylor', 'Gran Canaria',
    NULL, NULL, 9, '00', 10125000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 77, 77, 2406, 570, 368, 64, 304, 191, 86, 32, 79, 183,
        203, 444, 119, 306, 45, 56, 0.608, 0.591, 0.099, 10.3, 5.5, 0.8, 1.7),
    ('BKN', 2022, 76, 53, 2409, 671, 384, 55, 329, 283, 65, 49, 114, 239,
        229, 593, 163, 419, 50, 69, 0.538, 0.524, 0.136, 9.2, 2.9, -1.1, 0.5),
    ('TOT', 2023, 79, 14, 1954, 608, 377, 60, 317, 219, 59, 44, 73, 174,
        214, 539, 156, 422, 24, 35, 0.548, 0.542, 0.139, 11.1, 3.4, 0, 1),
    ('BKN', 2023, 49, 6, 1202, 364, 221, 38, 183, 137, 32, 29, 51, 120,
        126, 325, 97, 265, 15, 22, 0.544, 0.537, 0.139, 10.4, 1.8, -0.7, 0.4),
    ('PHX', 2023, 30, 8, 752, 244, 156, 22, 134, 82, 27, 15, 22, 54,
        88, 214, 59, 157, 9, 13, 0.555, 0.549, 0.139, 12.3, 1.7, 1.3, 0.6),
    ('PHX', 2024, 75, 22, 1837, 680, 349, 53, 296, 163, 67, 33, 65, 151,
        241, 570, 179, 441, 19, 26, 0.585, 0.580, 0.155, 12.6, 2.8, 0.1, 1),
    ('PHX', 2025, 78, 67, 2213, 765, 372, 59, 313, 208, 84, 32, 103, 177,
        263, 625, 212, 520, 27, 38, 0.596, 0.590, 0.143, 11.6, 4.6, 0.7, 1.5);
