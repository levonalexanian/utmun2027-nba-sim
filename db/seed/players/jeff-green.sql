-- https://www.nba.com/stats/player/201145
-- https://www.basketball-reference.com/players/g/greenje02.html
-- https://www.salaryswish.com/players/jeff-green

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jeff-green', 201145, 'Jeff Green', 'PF', NULL,
    80, 235, '1986-08-28', 'USA', 'Georgetown', 'Georgetown',
    2007, 5, 18, '32', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 75, 63, 1849, 772, 231, 41, 190, 96, 28, 27, 71, 151,
        277, 529, 53, 168, 165, 198, 0.627, 0.574, 0.163, 12.5, 3.9, -2.5, -0.2),
    ('DEN', 2022, 56, 4, 1091, 437, 144, 38, 106, 69, 18, 17, 46, 99,
        160, 328, 30, 104, 87, 117, 0.576, 0.534, 0.170, 11, 1.7, -3.4, -0.4),
    ('HOU', 2023, 78, 6, 1307, 509, 178, 46, 132, 70, 16, 31, 46, 100,
        167, 366, 53, 160, 122, 149, 0.590, 0.529, 0.155, 11.3, 2.6, -2.1, 0),
    ('HOU', 2024, 32, 3, 396, 172, 58, 11, 47, 20, 6, 4, 9, 32,
        61, 121, 29, 79, 21, 26, 0.649, 0.624, 0.147, 13.6, 1.3, 0.4, 0.2),
    ('HOU', 2025, 30, 0, 175, 67, 25, 7, 18, 8, 2, 2, 4, 12,
        25, 68, 12, 44, 5, 5, 0.477, 0.456, 0.178, 8.5, 0.2, -5.6, -0.2);
