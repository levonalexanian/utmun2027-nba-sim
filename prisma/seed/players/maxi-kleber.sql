-- https://www.nba.com/stats/player/1628467
-- https://www.basketball-reference.com/players/k/klebima01.html
-- https://www.salaryswish.com/players/maxi-kleber

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'maxi-kleber', 1628467, 'Maxi Kleber', 'PF', 'C',
    82, 240, '1992-01-29', 'Germany', 'Bayern Munich',
    NULL, NULL, 9, '14', 11000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 59, 21, 1450, 411, 350, 70, 280, 68, 30, 58, 47, 137,
        141, 354, 83, 255, 46, 65, 0.537, 0.516, 0.133, 11, 3, -0.4, 0.6),
    ('DAL', 2022, 37, 5, 930, 220, 135, 30, 105, 52, 12, 30, 27, 85,
        77, 169, 39, 112, 27, 38, 0.592, 0.571, 0.103, 8.7, 1.3, -2.2, 0),
    ('DAL', 2023, 43, 7, 871, 191, 143, 30, 113, 68, 17, 30, 28, 79,
        63, 146, 32, 92, 33, 47, 0.573, 0.541, 0.096, 8.8, 1.4, -1.3, 0.2),
    ('DAL', 2024, 34, 4, 637, 103, 95, 25, 70, 43, 9, 17, 23, 66,
        37, 96, 13, 49, 16, 21, 0.489, 0.453, 0.087, 5.6, 0.3, -3.8, -0.3),
    ('LAL', 2025, 43, 1, 461, 86, 84, 36, 48, 27, 18, 11, 17, 60,
        33, 73, 6, 26, 14, 26, 0.509, 0.493, 0.096, 8.1, 0.6, -3.9, -0.2);
