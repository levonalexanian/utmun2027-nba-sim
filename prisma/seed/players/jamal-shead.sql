-- https://www.basketball-reference.com/players/s/sheadja01.html
-- https://www.nba.com/stats/player/1642347
-- https://www.salaryswish.com/players/jamal-shead

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamal-shead', 1642347, 'Jamal Shead', 'PG', NULL,
    73, 200, '2002-07-24', 'USA', 'Houston', 'Houston',
    2024, 45, 2, '23', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2024, 75, 11, 1467, 533, 115, 30, 85, 316, 58, 10, 117, 158,
        204, 504, 72, 223, 53, 69, 0.499, 0.476, 0.186, 9.9, 0.8, -4.1, -0.8),
    ('TOR', 2025, 82, 12, 1852, 545, 143, 26, 117, 444, 76, 15, 112, 162,
        185, 504, 84, 262, 91, 116, 0.491, 0.450, 0.155, 10.5, 2.7, -2.3, -0.1);
