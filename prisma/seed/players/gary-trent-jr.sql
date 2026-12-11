-- https://www.nba.com/stats/player/1629018
-- https://www.basketball-reference.com/players/t/trentga02.html
-- https://www.salaryswish.com/players/gary-trentjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gary-trent-jr', 1629018, 'Gary Trent Jr.', 'SG', NULL,
    77, 204, '1999-01-18', 'USA', 'Duke', 'Duke',
    2018, 37, 8, '5', 3697106
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 70, 69, 2448, 1283, 191, 26, 165, 141, 122, 19, 73, 144,
        450, 1086, 209, 545, 174, 204, 0.546, 0.511, 0.218, 14.7, 5.6, 0.2, 1.3),
    ('TOR', 2022, 66, 44, 2118, 1148, 173, 30, 143, 106, 104, 14, 55, 102,
        405, 935, 166, 450, 172, 205, 0.560, 0.522, 0.217, 15, 4.5, 0.2, 1.2),
    ('TOR', 2023, 71, 41, 1994, 974, 188, 25, 163, 119, 77, 10, 47, 96,
        361, 847, 178, 453, 74, 96, 0.548, 0.531, 0.200, 12, 1.7, -2.6, -0.3),
    ('MIL', 2024, 74, 9, 1893, 824, 168, 20, 148, 87, 72, 4, 42, 124,
        283, 657, 180, 433, 78, 92, 0.591, 0.568, 0.171, 11.7, 3.3, -1.6, 0.2),
    ('MIL', 2025, 65, 21, 1377, 529, 67, 8, 59, 79, 34, 3, 41, 85,
        183, 473, 123, 342, 40, 52, 0.533, 0.517, 0.172, 8, -0.1, -5.4, -1.2);
