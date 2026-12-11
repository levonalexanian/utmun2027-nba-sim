-- https://www.nba.com/stats/player/1642853
-- https://www.basketball-reference.com/players/f/flemira01.html
-- https://www.salaryswish.com/players/rasheer-fleming

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'rasheer-fleming', 1642853, 'Rasheer Fleming', 'PF', NULL,
    81, 240, '2004-07-10', 'USA', 'St. Joseph''s (PA)', 'St. Joseph''s (PA)',
    2025, 31, 1, '20', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2025, 55, 1, 673, 238, 124, 57, 67, 16, 22, 21, 29, 64,
        87, 215, 45, 130, 19, 34, 0.517, 0.509, 0.163, 10.2, 0.8, -3.8, -0.3);
