-- https://www.basketball-reference.com/players/m/minotjo01.html
-- https://www.nba.com/stats/player/1631169
-- https://www.salaryswish.com/players/josh-minott

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'josh-minott', 1631169, 'Josh Minott', 'SF', NULL,
    80, 205, '2002-11-25', 'USA', 'Memphis', 'Memphis',
    2022, 45, 4, '00', 2378870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2022, 15, 0, 96, 46, 25, 5, 20, 5, 4, 6, 3, 10,
        18, 36, 2, 6, 8, 8, 0.582, 0.528, 0.189, 17.9, 0.3, -1.6, 0.0),
    ('MIN', 2023, 32, 0, 91, 50, 17, 4, 13, 8, 5, 5, 2, 10,
        17, 36, 4, 10, 12, 14, 0.593, 0.528, 0.214, 20.4, 0.4, 5.1, 0.2),
    ('MIN', 2024, 46, 0, 276, 119, 47, 12, 35, 18, 15, 12, 11, 34,
        44, 90, 14, 43, 17, 19, 0.605, 0.567, 0.172, 15.5, 0.9, 2.2, 0.3),
    ('TOT', 2025, 49, 11, 834, 364, 158, 48, 110, 46, 44, 24, 43, 73,
        126, 252, 64, 153, 48, 61, 0.653, 0.627, 0.168, 16.0, 2.4, 2.5, 1.0),
    ('BOS', 2025, 33, 10, 526, 192, 118, 40, 78, 33, 24, 12, 20, 51,
        69, 136, 34, 77, 20, 26, 0.651, 0.632, 0.138, 15.6, 1.9, 2.2, 0.6),
    ('BKN', 2025, 16, 1, 308, 172, 40, 8, 32, 13, 20, 12, 23, 22,
        57, 116, 30, 76, 28, 35, 0.654, 0.621, 0.219, 16.8, 0.5, 3.0, 0.4);
