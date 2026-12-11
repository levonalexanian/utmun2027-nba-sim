-- https://www.nba.com/stats/player/1629048?PerMode=Totals
-- https://www.basketball-reference.com/players/b/bitadgo01.html
-- https://www.salaryswish.com/players/goga-bitadze

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'goga-bitadze', 1629048, 'Goga Bitadze', 'C', NULL,
    83, 250, '1999-07-20', 'Georgia', 'Mega Basket',
    2019, 18, 7, '35', 8333333
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2021, 50, 16, 729, 349, 177, 79, 98, 55, 21, 42, 46, 107,
        131, 252, 23, 80, 64, 94, 0.595, 0.565, 0.199, 18.0, 1.9, -0.8, 0.2),
    ('TOT', 2022, 38, 1, 457, 167, 137, 61, 76, 39, 16, 26, 22, 64,
        69, 125, 6, 26, 23, 42, 0.582, 0.576, 0.154, 17.1, 1.3, 0.3, 0.3),
    ('IND', 2022, 21, 0, 202, 69, 49, 25, 24, 18, 9, 10, 12, 34,
        27, 52, 4, 14, 11, 24, 0.551, 0.558, 0.155, 13.9, 0.4, -1.1, 0.0),
    ('ORL', 2022, 17, 1, 255, 98, 88, 36, 52, 21, 7, 16, 10, 30,
        42, 73, 2, 12, 12, 18, 0.606, 0.589, 0.153, 19.7, 1.0, 1.3, 0.2),
    ('ORL', 2023, 62, 33, 957, 311, 286, 109, 177, 79, 32, 72, 44, 107,
        126, 209, 2, 14, 57, 87, 0.629, 0.608, 0.133, 17.8, 3.7, 2.1, 1.0),
    ('ORL', 2024, 70, 42, 1429, 502, 463, 167, 296, 137, 49, 98, 72, 150,
        207, 339, 3, 28, 85, 133, 0.631, 0.615, 0.143, 19.2, 5.8, 2.5, 1.6),
    ('ORL', 2025, 64, 3, 972, 375, 320, 137, 183, 84, 37, 61, 43, 136,
        152, 225, 2, 11, 69, 97, 0.700, 0.680, 0.135, 20.1, 4.4, 2.8, 1.2);
