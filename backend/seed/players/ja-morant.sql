-- https://www.nba.com/stats/player/1629630
-- https://www.basketball-reference.com/players/m/moranja01.html
-- https://www.salaryswish.com/players/ja-morant

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ja-morant', 1629630, 'Ja Morant', 'PG', NULL,
    74, 174, '1999-08-10', 'USA', 'Murray State', 'Murray State',
    2019, 2, 7, '12', 39446090
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 57, 57, 1889, 1564, 325, 77, 248, 384, 66, 22, 196, 86,
        580, 1177, 88, 256, 316, 415, 0.575, 0.530, 0.337, 24.4, 6.7, 6.1, 3.9),
    ('MEM', 2022, 61, 59, 1948, 1596, 357, 61, 296, 493, 66, 16, 206, 100,
        566, 1214, 92, 300, 372, 497, 0.557, 0.504, 0.349, 23.3, 6, 5.7, 3.8),
    ('MEM', 2023, 9, 9, 318, 226, 50, 6, 44, 73, 7, 5, 27, 19,
        80, 170, 14, 51, 52, 64, 0.570, 0.512, 0.304, 20.6, 0.8, 3.1, 0.4),
    ('MEM', 2024, 50, 50, 1519, 1159, 205, 34, 171, 364, 61, 12, 185, 113,
        404, 889, 88, 285, 263, 319, 0.563, 0.504, 0.322, 19.3, 3.5, 2.4, 1.7),
    ('MEM', 2025, 20, 20, 569, 389, 65, 8, 57, 161, 20, 6, 71, 40,
        132, 322, 20, 85, 105, 117, 0.521, 0.441, 0.325, 16.6, 0.3, -1.5, 0.1);
