-- https://www.nba.com/stats/player/1630695
-- https://www.basketball-reference.com/players/p/pottemi01.html
-- https://www.salaryswish.com/players/micah-potter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'micah-potter', 1630695, 'Micah Potter', 'C', 'PF',
    81, 248, '1998-04-06', 'USA', 'Wisconsin', 'Sioux Falls Skyforce',
    NULL, NULL, 5, '11', 1527805
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 3, 0, 31, 12, 9, 4, 5, 0, 1, 1, 1, 4,
        5, 11, 0, 2, 2, 2, 0.505, 0.455, 0.178, 13.6, 0, -7.1, 0),
    ('UTA', 2022, 7, 0, 52, 24, 16, 3, 13, 4, 1, 0, 2, 5,
        10, 15, 4, 7, 0, 0, 0.800, 0.800, 0.137, 18.6, 0.2, 3.5, 0.1),
    ('UTA', 2023, 16, 0, 186, 53, 43, 10, 33, 6, 4, 6, 5, 14,
        19, 40, 9, 21, 6, 8, 0.609, 0.588, 0.109, 11, 0.3, -2.3, 0),
    ('UTA', 2024, 38, 10, 705, 162, 164, 43, 121, 31, 14, 14, 31, 50,
        57, 135, 31, 98, 17, 20, 0.563, 0.537, 0.103, 8.5, 0.4, -3.5, -0.3),
    ('IND', 2025, 47, 7, 908, 458, 233, 58, 175, 69, 22, 15, 47, 82,
        151, 293, 71, 168, 85, 101, 0.679, 0.637, 0.180, 17, 2.6, 0.7, 0.6);
