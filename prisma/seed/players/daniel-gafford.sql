-- https://www.nba.com/stats/player/1629655
-- https://www.basketball-reference.com/players/g/gaffoda01.html
-- https://www.salaryswish.com/players/daniel-gafford

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'daniel-gafford', 1629655, 'Daniel Gafford', 'C', 'PF',
    82, 265, '1998-10-01', 'USA', 'Arkansas', 'Arkansas',
    2019, 38, 7, '21', 14386320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 72, 53, 1444, 677, 407, 155, 252, 68, 30, 99, 65, 170,
        285, 411, 0, 1, 107, 153, 0.708, 0.693, 0.167, 21.8, 6, 1.6, 1.3),
    ('WAS', 2022, 78, 47, 1604, 705, 433, 163, 270, 84, 33, 99, 85, 187,
        289, 395, 0, 0, 127, 187, 0.739, 0.732, 0.152, 19.7, 6.1, 1, 1.2),
    ('TOT', 2023, 74, 66, 1814, 814, 562, 195, 367, 115, 65, 153, 74, 227,
        348, 480, 0, 0, 118, 175, 0.731, 0.725, 0.147, 21.7, 7.8, 2.6, 2.1),
    ('DAL', 2023, 29, 21, 623, 324, 201, 64, 137, 46, 21, 56, 28, 80,
        145, 186, 0, 0, 34, 56, 0.769, 0.780, 0.164, 25, 3.3, 5.9, 1.3),
    ('WAS', 2023, 45, 45, 1192, 490, 361, 131, 230, 69, 44, 97, 46, 147,
        203, 294, 0, 0, 84, 119, 0.707, 0.690, 0.139, 19.9, 4.4, 0.9, 0.9),
    ('DAL', 2024, 57, 31, 1226, 701, 388, 155, 233, 80, 23, 102, 66, 152,
        283, 403, 0, 0, 135, 196, 0.716, 0.702, 0.195, 24.7, 5.9, 3.8, 1.8),
    ('DAL', 2025, 55, 44, 1194, 524, 378, 138, 240, 58, 42, 69, 63, 144,
        207, 316, 0, 0, 110, 161, 0.677, 0.655, 0.158, 18.8, 4.1, 0.7, 0.8);
