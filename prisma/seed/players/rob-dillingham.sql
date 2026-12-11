-- https://www.nba.com/stats/player/1642265
-- https://www.basketball-reference.com/players/d/dilliro01.html
-- https://www.salaryswish.com/players/rob-dillingham

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'rob-dillingham', 1642265, 'Rob Dillingham', 'PG', NULL,
    74, 175, '2005-01-04', 'USA', 'Kentucky', 'Kentucky',
    2024, 8, 2, '7', 6576120
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2024, 49, 1, 516, 219, 50, 12, 38, 98, 20, 1, 53, 37,
        93, 211, 25, 74, 8, 15, 0.503, 0.500, 0.227, 10.2, 0.1, -4.2, -0.3),
    ('TOT', 2025, 65, 0, 970, 409, 131, 19, 112, 143, 47, 6, 100, 114,
        163, 412, 42, 133, 41, 55, 0.469, 0.447, 0.231, 7.7, -1.1, -7.3, -1.3),
    ('MIN', 2025, 35, 0, 326, 121, 41, 5, 36, 58, 19, 3, 36, 36,
        47, 141, 12, 33, 15, 20, 0.404, 0.376, 0.240, 6, -0.5, -8.2, -0.5),
    ('CHI', 2025, 30, 0, 644, 288, 90, 14, 76, 85, 28, 3, 64, 78,
        116, 271, 30, 100, 26, 35, 0.503, 0.483, 0.227, 8.5, -0.6, -6.8, -0.8);
