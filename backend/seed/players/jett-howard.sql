-- https://www.nba.com/stats/player/1641724?PerMode=Totals
-- https://www.basketball-reference.com/players/h/howarje01.html
-- https://www.salaryswish.com/players/jett-howard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jett-howard', 1641724, 'Jett Howard', 'SF', NULL,
    80, 215, '2003-09-14', 'USA', 'Michigan', 'Michigan',
    2023, 11, 3, '13', 5529720
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2023, 18, 0, 67, 29, 7, 1, 6, 6, 2, 2, 3, 4,
        10, 30, 7, 25, 2, 4, 0.457, 0.450, 0.227, 8.6, 0.0, -1.8, 0.0),
    ('ORL', 2024, 60, 0, 701, 267, 70, 20, 50, 44, 13, 11, 36, 68,
        98, 262, 55, 186, 16, 23, 0.491, 0.479, 0.192, 7.1, 0.1, -5.3, -0.6),
    ('ORL', 2025, 55, 0, 695, 301, 87, 23, 64, 45, 10, 11, 15, 66,
        105, 251, 54, 145, 37, 39, 0.561, 0.526, 0.172, 11.2, 1.3, -1.8, 0.0);
