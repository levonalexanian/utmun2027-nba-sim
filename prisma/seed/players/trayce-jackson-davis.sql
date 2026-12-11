-- https://www.basketball-reference.com/players/j/jackstr02.html
-- https://www.nba.com/stats/player/1631218
-- https://www.salaryswish.com/players/trayce-jackson-davis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'trayce-jackson-davis', 1631218, 'Trayce Jackson-Davis', 'C', 'PF',
    81, 245, '2000-02-22', 'USA', 'Indiana', 'Indiana',
    2023, 57, 3, '32', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2023, 68, 16, 1130, 540, 341, 135, 206, 82, 29, 76, 49, 108,
        233, 332, 0, 1, 74, 132, 0.692, 0.702, 0.164, 21.6, 4.8, 2.8, 1.4),
    ('GSW', 2024, 62, 37, 967, 407, 311, 122, 189, 104, 23, 38, 45, 73,
        174, 302, 0, 3, 59, 102, 0.587, 0.576, 0.171, 18.5, 3.4, 1.2, 0.8),
    ('TOT', 2025, 53, 1, 496, 181, 145, 66, 79, 39, 17, 24, 22, 45,
        71, 124, 1, 1, 38, 74, 0.578, 0.577, 0.153, 16.6, 1.4, -0.4, 0.2),
    ('GSW', 2025, 36, 1, 411, 150, 112, 47, 65, 32, 13, 19, 18, 40,
        60, 102, 1, 1, 29, 52, 0.601, 0.593, 0.148, 16.0, 1.2, -0.4, 0.2),
    ('TOR', 2025, 17, 0, 85, 31, 33, 19, 14, 7, 4, 5, 4, 5,
        11, 22, 0, 0, 9, 22, 0.489, 0.500, 0.180, 19.3, 0.3, -0.5, 0.0);
