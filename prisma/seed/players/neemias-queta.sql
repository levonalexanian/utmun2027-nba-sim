-- https://www.basketball-reference.com/players/q/quetane01.html
-- https://www.nba.com/stats/player/1629674
-- https://www.salaryswish.com/players/neemias-queta

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'neemias-queta', 1629674, 'Neemias Queta', 'C', NULL,
    84, 248, '1999-07-13', 'Portugal', 'Utah State University', 'Utah State University',
    2021, 39, 5, '88', 2349578
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2021, 15, 0, 120, 45, 31, 14, 17, 6, 1, 8, 6, 18,
        17, 38, 0, 0, 11, 17, 0.495, 0.447, 0.184, 12.7, 0.1, -5.1, -0.1),
    ('SAC', 2022, 5, 0, 29, 12, 11, 5, 6, 1, 0, 2, 1, 7,
        6, 9, 0, 0, 0, 2, 0.607, 0.667, 0.161, 17.0, 0.1, -3.4, 0.0),
    ('BOS', 2023, 28, 0, 333, 154, 122, 53, 69, 20, 13, 21, 13, 50,
        67, 104, 0, 0, 20, 28, 0.662, 0.644, 0.169, 22.9, 1.8, 1.5, 0.3),
    ('BOS', 2024, 62, 6, 863, 310, 236, 89, 147, 45, 18, 42, 40, 106,
        132, 203, 0, 3, 46, 61, 0.674, 0.650, 0.137, 16.3, 3.2, -0.7, 0.3),
    ('BOS', 2025, 76, 75, 1926, 776, 636, 230, 406, 126, 60, 100, 75, 216,
        326, 499, 1, 8, 123, 175, 0.674, 0.654, 0.147, 20.3, 9.0, 2.8, 2.4);
