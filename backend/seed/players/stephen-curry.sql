-- https://www.nba.com/stats/player/201939
-- https://www.basketball-reference.com/players/c/curryst01.html
-- https://www.salaryswish.com/players/stephen-curry

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'stephen-curry', 201939, 'Stephen Curry', 'PG', NULL,
    74, 185, '1988-03-14', 'USA', 'Davidson', 'Davidson',
    2009, 7, 17, '30', 59606817
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 64, 64, 2211, 1630, 335, 34, 301, 404, 85, 23, 206, 130,
        535, 1224, 285, 750, 275, 298, 0.601, 0.554, 0.308, 21.4, 8, 5.8, 4.4),
    ('GSW', 2022, 56, 56, 1941, 1648, 341, 39, 302, 352, 52, 20, 179, 117,
        559, 1133, 273, 639, 257, 281, 0.656, 0.614, 0.310, 24.1, 7.8, 7.5, 4.7),
    ('GSW', 2023, 74, 74, 2421, 1956, 330, 37, 293, 379, 54, 28, 210, 117,
        650, 1445, 357, 876, 299, 324, 0.616, 0.573, 0.313, 20.6, 7.2, 5.2, 4.4),
    ('GSW', 2024, 70, 70, 2252, 1718, 310, 40, 270, 421, 80, 30, 200, 95,
        564, 1258, 311, 784, 279, 299, 0.618, 0.572, 0.298, 21.5, 7.9, 6.3, 4.8),
    ('GSW', 2025, 43, 41, 1329, 1142, 154, 17, 137, 203, 49, 17, 121, 75,
        374, 799, 190, 484, 204, 221, 0.637, 0.587, 0.325, 22.6, 4.1, 5.4, 2.5);
