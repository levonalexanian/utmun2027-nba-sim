-- https://www.nba.com/stats/player/1642349
-- https://www.basketball-reference.com/players/m/mitchaj01.html
-- https://www.salaryswish.com/players/ajay-mitchell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ajay-mitchell', 1642349, 'Ajay Mitchell', 'SG', 'PG',
    76, 190, '2002-06-25', 'Belgium', 'California-Santa Barbara', 'California-Santa Barbara',
    2024, 38, 2, '25', 3000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2024, 36, 1, 597, 234, 68, 18, 50, 64, 25, 4, 29, 68,
        91, 184, 23, 60, 29, 35, 0.587, 0.557, 0.162, 12.0, 1.5, -1.6, 0.1),
    ('OKC', 2025, 57, 16, 1473, 774, 190, 40, 150, 206, 71, 18, 81, 119,
        286, 590, 61, 176, 141, 162, 0.585, 0.536, 0.218, 16.8, 4.8, 1.9, 1.4);
