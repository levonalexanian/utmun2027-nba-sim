-- https://www.basketball-reference.com/players/p/poeltja01.html
-- https://www.nba.com/stats/player/1627751
-- https://www.salaryswish.com/players/jakob-poeltl

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jakob-poeltl', 1627751, 'Jakob Poeltl', 'C', NULL,
    84, 253, '1995-10-15', 'Austria', 'Utah', 'Utah',
    2016, 9, 10, '19', 19500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 68, 67, 1970, 915, 634, 262, 372, 189, 45, 118, 109, 212,
        410, 663, 1, 1, 94, 190, 0.613, 0.619, 0.183, 20.8, 6.9, 1.6, 1.7),
    ('TOT', 2022, 72, 71, 1906, 897, 653, 236, 417, 197, 66, 86, 125, 195,
        389, 618, 0, 1, 119, 201, 0.635, 0.629, 0.182, 21.0, 6.0, 1.9, 1.9),
    ('SAS', 2022, 46, 46, 1199, 556, 416, 152, 264, 141, 36, 52, 96, 118,
        239, 388, 0, 1, 78, 129, 0.625, 0.616, 0.186, 19.7, 2.9, 0.9, 0.9),
    ('TOR', 2022, 26, 25, 707, 341, 237, 84, 153, 56, 30, 34, 29, 77,
        150, 230, 0, 0, 41, 72, 0.652, 0.652, 0.175, 23.1, 3.1, 3.6, 1.0),
    ('TOR', 2023, 50, 50, 1319, 555, 429, 146, 283, 127, 35, 76, 77, 149,
        248, 378, 0, 0, 59, 107, 0.653, 0.656, 0.162, 18.9, 3.8, 0.7, 0.9),
    ('TOR', 2024, 57, 56, 1686, 824, 547, 189, 358, 158, 66, 71, 111, 176,
        363, 579, 1, 3, 97, 144, 0.641, 0.628, 0.187, 20.0, 5.5, 2.0, 1.7),
    ('TOR', 2025, 46, 44, 1149, 493, 323, 114, 209, 93, 40, 32, 57, 145,
        217, 310, 0, 0, 59, 98, 0.698, 0.700, 0.153, 18.1, 4.3, 1.6, 1.0);
