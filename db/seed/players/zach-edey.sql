-- https://www.nba.com/stats/player/1641744
-- https://www.basketball-reference.com/players/e/edeyza01.html
-- https://www.salaryswish.com/players/zach-edey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zach-edey', 1641744, 'Zach Edey', 'C', NULL,
    87, 305, '2002-05-14', 'Canada', 'Purdue', 'Purdue',
    2024, 9, 2, '14', 5945000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2024, 66, 55, 1416, 610, 548, 232, 316, 65, 36, 85, 88, 182,
        251, 433, 18, 52, 90, 127, 0.624, 0.600, 0.164, 18.2, 4.9, -0.1, 0.7),
    ('MEM', 2025, 11, 11, 284, 150, 122, 43, 79, 12, 7, 21, 26, 37,
        62, 98, 1, 5, 25, 32, 0.669, 0.638, 0.202, 20.7, 0.8, 0.5, 0.2);
