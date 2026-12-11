-- https://www.nba.com/stats/player/1630172
-- https://www.basketball-reference.com/players/w/willipa01.html
-- https://www.salaryswish.com/players/patrick-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'patrick-williams', 1630172, 'Patrick Williams', 'PF', NULL,
    78, 235, '2001-08-26', 'USA', 'Florida State', 'Florida State',
    2020, 4, 6, '44', 18000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 17, 9, 422, 153, 69, 17, 52, 15, 9, 9, 16, 28,
        54, 102, 15, 29, 30, 41, 0.637, 0.603, 0.142, 12.7, 0.9, -1.5, 0),
    ('CHI', 2022, 82, 65, 2323, 833, 327, 78, 249, 100, 72, 70, 101, 147,
        314, 677, 115, 277, 90, 105, 0.576, 0.549, 0.157, 11.2, 3.5, -1.3, 0.4),
    ('CHI', 2023, 43, 30, 1174, 429, 166, 46, 120, 66, 40, 33, 57, 87,
        159, 359, 59, 148, 52, 66, 0.553, 0.525, 0.166, 11, 1.2, -2.3, -0.1),
    ('CHI', 2024, 63, 36, 1576, 566, 237, 43, 194, 124, 48, 32, 86, 88,
        205, 516, 96, 272, 60, 83, 0.512, 0.490, 0.169, 9, 0.4, -3.7, -0.7),
    ('CHI', 2025, 72, 6, 1474, 505, 215, 49, 166, 105, 49, 26, 75, 93,
        178, 478, 95, 274, 54, 75, 0.494, 0.472, 0.166, 8.2, -0.1, -4.5, -0.9);
