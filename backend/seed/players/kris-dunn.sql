-- https://www.nba.com/stats/player/1627739
-- https://www.basketball-reference.com/players/d/dunnkr01.html
-- https://www.salaryswish.com/players/kris-dunn

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kris-dunn', 1627739, 'Kris Dunn', 'PG', NULL,
    75, 205, '1994-03-18', 'USA', 'Providence', 'Providence',
    2016, 5, 10, '8', 5426400
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 14, 3, 336, 106, 49, 9, 40, 79, 23, 3, 32, 38,
        44, 102, 1, 11, 17, 18, 0.482, 0.436, 0.183, 12.5, 0.2, -5.4, -0.3),
    ('UTA', 2022, 22, 3, 568, 290, 100, 9, 91, 124, 25, 10, 35, 58,
        116, 216, 17, 36, 41, 53, 0.606, 0.576, 0.202, 19.1, 1.9, 2.4, 0.6),
    ('UTA', 2023, 66, 32, 1249, 357, 189, 50, 139, 254, 68, 28, 79, 135,
        147, 313, 41, 111, 22, 32, 0.546, 0.535, 0.136, 12.8, 2, -0.1, 0.6),
    ('LAC', 2024, 74, 58, 1783, 474, 251, 53, 198, 210, 128, 27, 74, 197,
        192, 437, 75, 224, 15, 22, 0.531, 0.525, 0.127, 11.3, 4, 0.6, 1.2),
    ('LAC', 2025, 82, 68, 2230, 596, 271, 58, 213, 295, 131, 14, 111, 189,
        227, 477, 80, 214, 62, 81, 0.581, 0.560, 0.124, 11.3, 4, -0.8, 0.6);
