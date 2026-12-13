-- https://www.nba.com/stats/player/1642264
-- https://www.basketball-reference.com/players/c/castlst01.html
-- https://www.salaryswish.com/players/stephon-castle

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'stephon-castle', 1642264, 'Stephon Castle', 'PG', NULL,
    78, 215, '2004-11-01', 'USA', 'Connecticut', 'Connecticut',
    2024, 4, 2, '5', 9560520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2024, 81, 47, 2162, 1190, 297, 89, 208, 332, 74, 22, 177, 164,
        423, 988, 95, 333, 249, 344, 0.522, 0.476, 0.260, 13.7, 1.1, -3.2, -0.6),
    ('SAS', 2025, 68, 67, 2038, 1133, 362, 98, 264, 502, 78, 19, 217, 222,
        385, 817, 81, 244, 282, 384, 0.575, 0.521, 0.249, 17.4, 5.8, 1.9, 2);
