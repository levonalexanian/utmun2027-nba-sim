-- https://www.nba.com/stats/player/1629645
-- https://www.basketball-reference.com/players/p/porteke02.html
-- https://www.salaryswish.com/players/kevin-porterjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kevin-porter-jr', 1629645, 'Kevin Porter Jr.', 'PG', 'SG',
    77, 203, '2000-05-04', 'USA', 'Southern California', 'Southern California',
    2019, 30, 6, '7', 5134000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 61, 61, 1907, 949, 267, 43, 224, 376, 69, 22, 192, 156,
        335, 808, 155, 413, 124, 193, 0.531, 0.511, 0.241, 13.5, 0.8, -1.6, 0.2),
    ('HOU', 2022, 59, 59, 2024, 1130, 314, 76, 238, 338, 82, 17, 188, 156,
        391, 884, 141, 385, 207, 264, 0.565, 0.522, 0.243, 16.2, 2.9, 0.6, 1.3),
    ('TOT', 2024, 75, 4, 1482, 771, 278, 42, 236, 256, 81, 13, 136, 119,
        293, 652, 55, 177, 130, 169, 0.531, 0.492, 0.254, 15.4, 2.2, -0.6, 0.5),
    ('LAC', 2024, 45, 2, 884, 419, 160, 29, 131, 144, 43, 11, 84, 70,
        172, 407, 26, 106, 49, 76, 0.476, 0.455, 0.259, 12.1, 0.2, -2.5, -0.1),
    ('MIL', 2024, 30, 2, 598, 352, 118, 13, 105, 112, 38, 2, 52, 49,
        121, 245, 29, 71, 81, 93, 0.616, 0.553, 0.248, 20.2, 2, 2.1, 0.6),
    ('MIL', 2025, 38, 36, 1261, 661, 198, 34, 164, 280, 83, 19, 110, 88,
        239, 514, 46, 143, 137, 156, 0.567, 0.510, 0.243, 18.7, 2.8, 2.1, 1.3);
