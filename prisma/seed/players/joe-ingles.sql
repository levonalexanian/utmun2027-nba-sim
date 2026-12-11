-- https://www.nba.com/stats/player/204060
-- https://www.basketball-reference.com/players/i/inglejo01.html
-- https://www.salaryswish.com/players/joe-ingles

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'joe-ingles', 204060, 'Joe Ingles', 'SF', NULL,
    80, 220, '1987-10-02', 'Australia', NULL, 'Maccabi Tel Aviv',
    NULL, NULL, 12, '7', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 45, 15, 1122, 325, 131, 12, 119, 158, 23, 5, 46, 82,
        115, 285, 78, 225, 17, 22, 0.551, 0.540, 0.132, 10, 2.2, -0.3, 0.5),
    ('MIL', 2022, 46, 0, 1044, 317, 128, 13, 115, 150, 33, 6, 55, 74,
        108, 248, 83, 203, 18, 21, 0.616, 0.603, 0.126, 10.7, 2.3, -0.7, 0.3),
    ('ORL', 2023, 68, 0, 1169, 296, 142, 18, 124, 203, 43, 5, 67, 88,
        99, 227, 70, 161, 28, 34, 0.612, 0.590, 0.116, 10.6, 2.6, -0.5, 0.5),
    ('MIN', 2024, 19, 1, 114, 15, 11, 2, 9, 23, 2, 0, 9, 12,
        6, 23, 3, 15, 0, 0, 0.326, 0.326, 0.122, 2.4, -0.1, -7, -0.1),
    ('MIN', 2025, 27, 2, 153, 41, 19, 0, 19, 34, 9, 2, 14, 9,
        16, 27, 7, 16, 2, 2, 0.735, 0.722, 0.115, 13, 0.4, 0.2, 0.1);
