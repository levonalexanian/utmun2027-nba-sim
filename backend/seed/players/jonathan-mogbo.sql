-- https://www.basketball-reference.com/players/m/mogbojo01.html
-- https://www.nba.com/stats/player/1642367
-- https://www.salaryswish.com/players/jonathan-mogbo

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jonathan-mogbo', 1642367, 'Jonathan Mogbo', 'PF', NULL,
    81, 225, '2001-10-29', 'USA', 'San Francisco', 'San Francisco',
    2024, 31, 2, '2', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2024, 63, 18, 1286, 389, 311, 109, 202, 146, 55, 34, 70, 136,
        156, 356, 17, 70, 60, 82, 0.496, 0.462, 0.150, 11.9, 1.9, -1.9, 0.0),
    ('TOR', 2025, 40, 0, 249, 61, 68, 19, 49, 25, 11, 8, 14, 26,
        26, 44, 0, 1, 9, 14, 0.608, 0.591, 0.111, 12.8, 0.6, -0.7, 0.1);
