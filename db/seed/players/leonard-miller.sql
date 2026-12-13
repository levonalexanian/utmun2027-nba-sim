-- https://www.nba.com/stats/player/1631159
-- https://www.basketball-reference.com/players/m/millele01.html
-- https://www.salaryswish.com/players/leonard-miller

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'leonard-miller', 1631159, 'Leonard Miller', 'SF', NULL,
    82, 220, '2003-11-26', 'Canada', NULL, 'NBA G League Ignite',
    2023, 33, 3, '11', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2023, 17, 0, 52, 29, 20, 5, 15, 8, 2, 1, 1, 5,
        13, 20, 2, 5, 1, 2, 0.694, 0.700, 0.186, 27, 0.3, 9.6, 0.2),
    ('MIN', 2024, 13, 0, 32, 20, 11, 3, 8, 0, 2, 1, 2, 2,
        6, 15, 0, 5, 8, 8, 0.540, 0.400, 0.278, 19.9, 0.1, -3.7, 0),
    ('TOT', 2025, 46, 12, 719, 361, 181, 54, 127, 40, 17, 15, 36, 65,
        145, 262, 32, 99, 39, 53, 0.633, 0.615, 0.187, 15.9, 1.6, -1.3, 0.1),
    ('MIN', 2025, 19, 0, 95, 44, 25, 7, 18, 5, 4, 0, 9, 12,
        18, 33, 1, 12, 7, 11, 0.581, 0.561, 0.208, 12.2, 0.1, -5.8, -0.1),
    ('CHI', 2025, 27, 12, 624, 317, 156, 47, 109, 35, 13, 15, 27, 53,
        127, 229, 31, 87, 32, 42, 0.640, 0.622, 0.183, 16.5, 1.5, -0.6, 0.2);
