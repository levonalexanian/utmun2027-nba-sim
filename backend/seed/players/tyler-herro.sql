-- https://www.nba.com/stats/player/1629639?PerMode=Totals
-- https://www.basketball-reference.com/players/h/herroty01.html
-- https://www.salaryswish.com/players/tyler-herro

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyler-herro', 1629639, 'Tyler Herro', 'SG', NULL,
    77, 195, '2000-01-20', 'USA', 'Kentucky', 'Kentucky',
    2019, 13, 7, '14', 31000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 66, 10, 2151, 1367, 329, 32, 297, 263, 44, 8, 174, 95,
        501, 1122, 175, 439, 190, 219, 0.561, 0.525, 0.288, 16.2, 3.8, 0.7, 1.5),
    ('MIA', 2022, 67, 67, 2335, 1347, 360, 27, 333, 280, 51, 16, 158, 101,
        487, 1109, 203, 537, 170, 182, 0.566, 0.531, 0.256, 15.3, 3.5, 0.6, 1.6),
    ('MIA', 2023, 42, 40, 1407, 875, 222, 19, 203, 188, 30, 3, 93, 63,
        324, 735, 132, 333, 95, 111, 0.558, 0.531, 0.278, 15.7, 2.0, 0.8, 1.0),
    ('MIA', 2024, 77, 77, 2725, 1840, 399, 35, 364, 424, 69, 17, 198, 85,
        651, 1378, 251, 670, 287, 327, 0.605, 0.563, 0.280, 19.7, 7.4, 3.1, 3.5),
    ('MIA', 2025, 33, 28, 1033, 677, 158, 14, 144, 136, 23, 12, 64, 62,
        247, 515, 84, 222, 99, 108, 0.602, 0.561, 0.247, 17.1, 2.4, 2.0, 1.1);
