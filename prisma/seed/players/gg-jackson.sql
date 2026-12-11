-- https://www.nba.com/stats/player/1641713
-- https://www.basketball-reference.com/players/j/jacksgg01.html
-- https://www.salaryswish.com/players/gg-jackson-ii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gg-jackson', 1641713, 'GG Jackson II', 'PF', NULL,
    81, 210, '2004-12-17', 'USA', 'South Carolina', 'South Carolina',
    2023, 45, 3, '45', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2023, 48, 18, 1233, 699, 196, 53, 143, 59, 28, 24, 65, 64,
        241, 563, 102, 286, 115, 153, 0.554, 0.519, 0.242, 13.7, 1.2, -2, 0),
    ('MEM', 2024, 29, 3, 459, 209, 92, 27, 65, 29, 12, 5, 31, 30,
        74, 199, 32, 95, 29, 40, 0.482, 0.452, 0.217, 9.3, 0.1, -5.3, -0.4),
    ('MEM', 2025, 55, 28, 1178, 686, 235, 49, 186, 81, 31, 44, 85, 75,
        255, 514, 64, 193, 112, 151, 0.591, 0.558, 0.235, 15.6, 1.3, -1.2, 0.2);
