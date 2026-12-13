-- https://www.nba.com/stats/player/1642346
-- https://www.basketball-reference.com/players/d/dunnry01.html
-- https://www.salaryswish.com/players/ryan-dunn

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ryan-dunn', 1642346, 'Ryan Dunn', 'SF', 'PF',
    79, 216, '2003-01-07', 'USA', 'Virginia', 'Virginia',
    2024, 28, 2, '0', 2557760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2024, 74, 44, 1410, 511, 267, 92, 175, 57, 44, 40, 40, 162,
        205, 477, 82, 264, 19, 39, 0.517, 0.516, 0.167, 10.7, 1, -4.1, -0.7),
    ('PHX', 2025, 70, 16, 1355, 407, 297, 99, 198, 102, 60, 29, 56, 130,
        164, 362, 56, 169, 23, 47, 0.532, 0.530, 0.137, 11.7, 2.6, -0.9, 0.4);
