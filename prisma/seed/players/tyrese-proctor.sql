-- https://www.nba.com/stats/player/1642878
-- https://www.basketball-reference.com/players/p/proctty01.html
-- https://www.salaryswish.com/players/tyrese-proctor

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyrese-proctor', 1642878, 'Tyrese Proctor', 'PG', NULL,
    76, 185, '2004-04-01', 'Australia', 'Duke', 'Duke',
    2025, 49, 1, '24', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2025, 50, 1, 545, 272, 64, 11, 53, 74, 25, 0, 40, 59,
        93, 225, 46, 131, 40, 45, 0.556, 0.516, 0.220, 12.2, 0.7, -2.8, -0.1);
