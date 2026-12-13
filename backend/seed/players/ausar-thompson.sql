-- https://www.nba.com/stats/player/1641709
-- https://www.basketball-reference.com/players/t/thompau01.html
-- https://www.salaryswish.com/players/ausar-thompson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ausar-thompson', 1641709, 'Ausar Thompson', 'SF', NULL,
    79, 205, '2003-01-30', 'USA', NULL, 'Overtime Elite',
    2023, 5, 3, '9', 8775000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2023, 63, 38, 1583, 556, 402, 129, 273, 120, 68, 59, 84, 175,
        232, 480, 21, 113, 71, 119, 0.522, 0.505, 0.166, 12.8, 1.8, -2.2, -0.1),
    ('DET', 2024, 59, 48, 1328, 594, 303, 111, 192, 134, 98, 40, 80, 164,
        246, 460, 11, 49, 91, 142, 0.568, 0.547, 0.191, 17.2, 3.8, 1.7, 1.2),
    ('DET', 2025, 73, 72, 1896, 721, 418, 150, 268, 228, 146, 69, 110, 198,
        303, 577, 6, 24, 109, 191, 0.545, 0.530, 0.169, 16.2, 5.7, 3.1, 2.4);
