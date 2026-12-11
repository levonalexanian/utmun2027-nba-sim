-- https://www.nba.com/stats/player/1629020
-- https://www.basketball-reference.com/players/v/vandeja01.html
-- https://www.salaryswish.com/players/jarred-vanderbilt

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jarred-vanderbilt', 1629020, 'Jarred Vanderbilt', 'PF', 'SF',
    80, 214, '1999-04-03', 'USA', 'Kentucky', 'Kentucky',
    2018, 41, 8, '2', 11571429
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 74, 67, 1880, 512, 624, 215, 409, 94, 99, 46, 73, 181,
        212, 361, 2, 14, 86, 131, 0.612, 0.590, 0.109, 15.3, 6, 0.2, 1.1),
    ('TOT', 2022, 78, 65, 1879, 619, 582, 170, 412, 184, 83, 21, 97, 190,
        247, 451, 29, 90, 96, 139, 0.604, 0.580, 0.136, 15.1, 5.2, 1.1, 1.5),
    ('LAL', 2022, 26, 24, 625, 187, 173, 49, 124, 42, 30, 6, 29, 57,
        74, 140, 10, 33, 29, 37, 0.598, 0.564, 0.125, 13.2, 1.5, 0.2, 0.4),
    ('UTA', 2022, 52, 41, 1254, 432, 409, 121, 288, 142, 53, 15, 68, 133,
        173, 311, 19, 57, 67, 102, 0.607, 0.587, 0.141, 16, 3.6, 1.5, 1.1),
    ('LAL', 2023, 29, 6, 581, 150, 138, 41, 97, 36, 36, 5, 28, 43,
        59, 114, 8, 27, 24, 36, 0.578, 0.553, 0.117, 11.6, 1.1, -1.6, 0),
    ('LAL', 2024, 36, 2, 581, 147, 182, 68, 114, 41, 35, 10, 29, 67,
        59, 121, 9, 32, 20, 36, 0.537, 0.525, 0.125, 13.2, 1.4, -1, 0.2),
    ('LAL', 2025, 65, 3, 1128, 288, 292, 80, 212, 84, 55, 19, 56, 104,
        113, 240, 29, 99, 33, 56, 0.544, 0.531, 0.124, 11.2, 1.8, -1.5, 0.1);
