-- https://www.nba.com/stats/player/1641718
-- https://www.basketball-reference.com/players/g/georgke01.html
-- https://www.salaryswish.com/players/keyonte-george

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keyonte-george', 1641718, 'Keyonte George', 'PG', 'SG',
    76, 185, '2003-11-08', 'USA', 'Baylor', 'Baylor',
    2023, 16, 3, '3', 4278960
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2023, 75, 44, 2023, 974, 211, 15, 196, 332, 36, 7, 188, 91,
        319, 815, 147, 440, 189, 223, 0.533, 0.482, 0.228, 10.4, -0.3, -4.4, -1.2),
    ('UTA', 2024, 67, 35, 2108, 1125, 253, 26, 227, 377, 46, 9, 183, 111,
        359, 919, 174, 507, 233, 285, 0.539, 0.485, 0.243, 12.9, 1.1, -2.7, -0.3),
    ('UTA', 2025, 54, 54, 1786, 1275, 199, 23, 176, 332, 58, 14, 166, 120,
        402, 881, 134, 361, 337, 378, 0.609, 0.532, 0.279, 18.5, 3.3, 0.9, 1.3);
