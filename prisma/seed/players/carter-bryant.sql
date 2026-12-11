-- https://www.nba.com/stats/player/1642868
-- https://www.basketball-reference.com/players/b/bryanca01.html
-- https://www.salaryswish.com/players/carter-bryant

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'carter-bryant', 1642868, 'Carter Bryant', 'PF', NULL,
    78, 220, '2005-11-26', 'USA', 'Arizona', 'Arizona',
    2025, 14, 1, '11', 4900320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2025, 71, 0, 818, 298, 178, 38, 140, 47, 16, 23, 33, 94,
        108, 265, 52, 155, 30, 42, 0.526, 0.506, 0.163, 9.9, 1.3, -3, -0.2);
