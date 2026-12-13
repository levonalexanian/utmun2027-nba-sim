-- https://www.nba.com/stats/player/1642883?PerMode=Totals
-- https://www.basketball-reference.com/players/j/jamessi01.html
-- https://www.salaryswish.com/players/sion-james

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'sion-james', 1642883, 'Sion James', 'SG', 'PG',
    77, 220, '2002-12-04', 'USA', 'Duke', 'Duke',
    2025, 33, 1, '4', 2296274
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2025, 82, 19, 1843, 441, 287, 49, 238, 163, 52, 20, 65, 148,
        138, 372, 83, 236, 82, 98, 0.531, 0.483, 0.110, 8.3, 3.1, -2.0, 0.0);
