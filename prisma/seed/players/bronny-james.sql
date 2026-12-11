-- https://www.nba.com/stats/player/1642355
-- https://www.basketball-reference.com/players/j/jamesbr02.html
-- https://www.salaryswish.com/players/bronny-james

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bronny-james', 1642355, 'Bronny James', 'SG', 'PG',
    74, 210, '2004-10-06', 'USA', 'Southern California', 'Southern California',
    2024, 55, 2, '9', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2024, 27, 1, 181, 62, 18, 4, 14, 22, 9, 3, 13, 13,
        21, 67, 9, 32, 11, 14, 0.424, 0.381, 0.209, 7.1, -0.2, -7.2, -0.2),
    ('LAL', 2025, 42, 1, 375, 122, 23, 5, 18, 51, 19, 4, 25, 28,
        47, 115, 22, 57, 6, 7, 0.517, 0.504, 0.167, 9, 0.1, -4.3, -0.2);
