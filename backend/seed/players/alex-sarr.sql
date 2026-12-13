-- https://www.nba.com/stats/player/1642259?PerMode=Totals
-- https://www.basketball-reference.com/players/s/sarral01.html
-- https://www.salaryswish.com/players/alexandre-sarr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'alex-sarr', 1642259, 'Alex Sarr', 'C', NULL,
    84, 205, '2005-04-26', 'France', 'Perth Wildcats',
    2024, 2, 2, '20', 11808240
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2024, 67, 67, 1814, 869, 435, 124, 311, 161, 44, 101, 114, 146,
        326, 828, 105, 341, 112, 165, 0.482, 0.457, 0.235, 12.9, -0.3, -3.3, -0.6),
    ('WAS', 2025, 48, 48, 1305, 783, 355, 105, 250, 130, 39, 95, 82, 105,
        316, 656, 50, 150, 101, 146, 0.544, 0.520, 0.257, 19.4, 1.6, 0.7, 0.9);
