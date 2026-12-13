-- https://www.nba.com/stats/player/201959
-- https://www.basketball-reference.com/players/g/gibsota01.html
-- https://www.salaryswish.com/players/taj-gibson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'taj-gibson', 201959, 'Taj Gibson', 'C', 'PF',
    81, 232, '1985-06-24', 'USA', 'Southern California', 'Southern California',
    2009, 26, 17, '67', 960753
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 52, 4, 946, 229, 229, 88, 141, 32, 22, 40, 27, 137,
        86, 166, 15, 38, 42, 52, 0.606, 0.563, 0.100, 12, 2.7, -2, 0),
    ('WAS', 2022, 49, 2, 480, 168, 93, 32, 61, 34, 15, 12, 26, 84,
        65, 125, 8, 24, 30, 42, 0.585, 0.552, 0.153, 11.4, 0.8, -3.2, -0.1),
    ('TOT', 2023, 20, 1, 205, 34, 37, 12, 25, 11, 3, 7, 5, 31,
        15, 37, 2, 10, 2, 2, 0.449, 0.432, 0.090, 5.9, 0.2, -5.3, -0.2),
    ('DET', 2023, 4, 0, 39, 18, 9, 2, 7, 2, 1, 1, 0, 3,
        8, 14, 2, 4, 0, 0, 0.643, 0.643, 0.153, 17.6, 0.1, 1.7, 0),
    ('NYK', 2023, 16, 1, 165, 16, 28, 10, 18, 9, 2, 6, 5, 28,
        7, 23, 0, 6, 2, 2, 0.335, 0.304, 0.076, 3.2, 0.1, -6.9, -0.2),
    ('CHA', 2024, 37, 11, 409, 107, 120, 51, 69, 21, 9, 18, 25, 54,
        47, 95, 1, 2, 12, 20, 0.515, 0.500, 0.134, 10.8, 0.4, -5.3, -0.3),
    ('MEM', 2025, 10, 1, 97, 34, 27, 11, 16, 6, 2, 1, 1, 14,
        12, 26, 3, 6, 7, 8, 0.576, 0.519, 0.131, 13.6, 0.3, -3.5, 0);
