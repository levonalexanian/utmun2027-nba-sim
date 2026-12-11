-- https://www.nba.com/stats/player/1627780
-- https://www.basketball-reference.com/players/p/paytoga02.html
-- https://www.salaryswish.com/players/gary-paytonii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gary-payton-ii', 1627780, 'Gary Payton II', 'SG', 'PG',
    74, 195, '1992-12-01', 'USA', 'Oregon State', 'Rio Grande Valley Vipers',
    NULL, NULL, 10, '0', 3303774
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 71, 16, 1247, 502, 247, 72, 175, 64, 96, 22, 40, 131,
        212, 344, 43, 120, 35, 58, 0.679, 0.679, 0.143, 17.8, 5.2, 3.7, 1.8),
    ('TOT', 2022, 22, 1, 367, 101, 69, 24, 45, 30, 22, 5, 16, 43,
        41, 69, 13, 26, 6, 7, 0.701, 0.688, 0.103, 13.3, 1, 0.3, 0.2),
    ('GSW', 2022, 7, 0, 112, 40, 30, 14, 16, 8, 6, 4, 4, 14,
        17, 28, 4, 9, 2, 3, 0.682, 0.679, 0.125, 17.7, 0.4, 2.4, 0.1),
    ('POR', 2022, 15, 1, 255, 61, 39, 10, 29, 22, 16, 1, 12, 29,
        24, 41, 9, 17, 4, 4, 0.713, 0.695, 0.093, 11.3, 0.5, -0.6, 0.1),
    ('GSW', 2023, 44, 0, 680, 240, 113, 46, 67, 48, 39, 18, 27, 77,
        103, 183, 20, 55, 14, 23, 0.621, 0.617, 0.136, 13.9, 1.8, 0.9, 0.5),
    ('GSW', 2024, 62, 11, 927, 400, 185, 53, 132, 83, 52, 17, 39, 108,
        171, 298, 31, 95, 27, 38, 0.635, 0.626, 0.161, 16.2, 3, 1.4, 0.8),
    ('GSW', 2025, 73, 1, 1142, 547, 265, 101, 164, 123, 67, 21, 62, 132,
        242, 415, 37, 127, 26, 40, 0.632, 0.628, 0.184, 18.3, 3.5, 1.9, 1.1);
