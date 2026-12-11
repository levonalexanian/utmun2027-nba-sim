-- https://www.nba.com/stats/player/1642854?PerMode=Totals
-- https://www.basketball-reference.com/players/n/newelas01.html
-- https://www.salaryswish.com/players/asa-newell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'asa-newell', 1642854, 'Asa Newell', 'PF', 'C',
    82, 220, '2005-10-05', 'USA', 'Georgia', 'Georgia',
    2025, 23, 1, '14', 3087480
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2025, 44, 2, 500, 227, 96, 44, 52, 26, 16, 15, 23, 65,
        91, 169, 29, 75, 16, 29, 0.624, 0.624, 0.171, 14.2, 1.2, -1.5, 0.1);
