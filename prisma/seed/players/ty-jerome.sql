-- https://www.nba.com/stats/player/1629660
-- https://www.basketball-reference.com/players/j/jeromty01.html
-- https://www.salaryswish.com/players/ty-jerome

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ty-jerome', 1629660, 'Ty Jerome', 'SG', NULL,
    77, 195, '1997-07-08', 'USA', 'Virginia', 'Virginia',
    2019, 24, 7, '2', 8781000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 48, 4, 801, 340, 78, 19, 59, 109, 30, 5, 37, 73,
        124, 328, 54, 186, 38, 47, 0.488, 0.460, 0.208, 11.3, 0.5, -2.3, -0.1),
    ('GSW', 2022, 45, 2, 816, 309, 78, 7, 71, 135, 23, 5, 30, 64,
        118, 242, 35, 90, 38, 41, 0.594, 0.560, 0.149, 12.8, 2.1, -0.8, 0.3),
    ('CLE', 2023, 2, 0, 15, 4, 1, 1, 0, 3, 0, 0, 1, 2,
        2, 4, 0, 1, 0, 0, 0.500, 0.500, 0.147, 7.6, 0, -4.9, 0),
    ('CLE', 2024, 70, 3, 1392, 878, 173, 50, 123, 237, 78, 3, 92, 102,
        319, 618, 111, 253, 129, 148, 0.643, 0.606, 0.236, 21, 5.9, 4.3, 2.2),
    ('MEM', 2025, 15, 15, 339, 295, 42, 11, 31, 85, 16, 4, 27, 31,
        102, 215, 42, 100, 49, 56, 0.616, 0.572, 0.327, 25.6, 1.3, 7.7, 0.8);
