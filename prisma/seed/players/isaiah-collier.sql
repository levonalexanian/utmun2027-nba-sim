-- https://www.nba.com/stats/player/1642268
-- https://www.basketball-reference.com/players/c/colliis01.html
-- https://www.salaryswish.com/players/isaiah-collier

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaiah-collier', 1642268, 'Isaiah Collier', 'PG', NULL,
    76, 210, '2004-10-08', 'USA', 'Southern California', 'Southern California',
    2024, 29, 2, '8', 2538200
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2024, 71, 46, 1839, 615, 235, 32, 203, 446, 66, 16, 208, 149,
        234, 555, 42, 169, 105, 154, 0.494, 0.459, 0.189, 9.7, -0.8, -5.3, -1.6),
    ('UTA', 2025, 59, 19, 1517, 688, 150, 21, 129, 423, 66, 20, 148, 138,
        255, 515, 27, 100, 151, 209, 0.567, 0.521, 0.204, 14.8, 1.7, -2.4, -0.2);
