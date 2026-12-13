-- https://www.nba.com/stats/player/1642404
-- https://www.basketball-reference.com/players/l/laniech01.html
-- https://www.salaryswish.com/players/chaz-lanier

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'chaz-lanier', 1642404, 'Chaz Lanier', 'SG', NULL,
    75, 206, '2001-12-19', 'USA', 'Tennessee', 'Tennessee',
    2025, 37, 1, '20', 1372870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2025, 34, 0, 262, 80, 23, 8, 15, 17, 7, 0, 3, 12,
        28, 89, 19, 67, 5, 6, 0.436, 0.421, 0.150, 6.6, 0.3, -5.1, -0.2);
