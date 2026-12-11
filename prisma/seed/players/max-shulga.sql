-- https://www.basketball-reference.com/players/s/shulgma01.html
-- https://www.nba.com/stats/player/1642917
-- https://www.salaryswish.com/players/max-shulga

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'max-shulga', 1642917, 'Max Shulga', 'SG', 'PG',
    76, 210, '2002-06-25', 'Ukraine', 'VCU', 'VCU',
    2025, 57, 1, '44', 212145
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2025, 11, 1, 36, 7, 6, 3, 3, 2, 1, 0, 3, 10,
        2, 8, 1, 4, 2, 2, 0.394, 0.313, 0.143, 0.2, 0.0, -11.5, -0.1);
