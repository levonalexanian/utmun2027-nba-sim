-- https://www.nba.com/stats/player/1641750?PerMode=Totals
-- https://www.basketball-reference.com/players/k/kalkbry01.html
-- https://www.salaryswish.com/players/ryan-kalkbrenner

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ryan-kalkbrenner', 1641750, 'Ryan Kalkbrenner', 'C', NULL,
    85, 256, '2002-01-17', 'USA', 'Creighton', 'Creighton',
    2025, 34, 1, '11', 2296274
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2025, 69, 31, 1479, 521, 377, 167, 210, 54, 32, 101, 62, 107,
        219, 291, 0, 5, 83, 116, 0.762, 0.753, 0.116, 17.9, 5.7, 1.8, 1.4);
