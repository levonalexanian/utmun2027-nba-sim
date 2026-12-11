-- https://www.nba.com/stats/player/1642353
-- https://www.basketball-reference.com/players/c/chrisca02.html
-- https://www.salaryswish.com/players/cameron-christie

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cameron-christie', 1642353, 'Cam Christie', 'SG', 'PG',
    77, 190, '2005-07-24', 'USA', 'Minnesota', 'Minnesota',
    2024, 46, 2, '12', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2024, 13, 0, 59, 18, 12, 3, 9, 6, 5, 1, 2, 4,
        7, 24, 2, 13, 2, 4, 0.349, 0.333, 0.205, 9.1, 0, -2.5, 0),
    ('LAC', 2025, 55, 0, 480, 156, 78, 19, 59, 31, 16, 3, 22, 19,
        53, 139, 12, 49, 38, 50, 0.484, 0.424, 0.169, 9.2, 0.2, -4.6, -0.3);
