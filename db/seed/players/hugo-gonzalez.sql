-- https://www.basketball-reference.com/players/g/gonzahu01.html
-- https://www.nba.com/stats/player/1642864
-- https://www.salaryswish.com/players/hugo-gonzalez
-- https://www.nba.com/player/1642864/hugo-gonzalez

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'hugo-gonzalez', 1642864, 'Hugo González', 'SF', NULL,
    78, 200, '2006-02-05', 'Spain', 'Real Madrid',
    2025, 28, 1, '28', 2521380
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2025, 74, 3, 1084, 289, 246, 62, 184, 40, 42, 21, 38, 124,
        117, 246, 42, 116, 13, 26, 0.561, 0.561, 0.118, 10.2, 2.2, -1.5, 0.1);
