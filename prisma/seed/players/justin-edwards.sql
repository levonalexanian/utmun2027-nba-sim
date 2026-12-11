-- https://www.basketball-reference.com/players/e/edwarju01.html
-- https://www.nba.com/stats/player/1642348
-- https://www.salaryswish.com/players/justin-edwards

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'justin-edwards', 1642348, 'Justin Edwards', 'SF', 'SG',
    79, 217, '2003-12-16', 'USA', 'Kentucky', 'Kentucky',
    NULL, NULL, 2, '11', 2048494
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2024, 44, 26, 1155, 445, 148, 46, 102, 69, 45, 16, 49, 98,
        172, 378, 69, 190, 32, 46, 0.559, 0.546, 0.169, 11.3, 0.9, -3.7, -0.5),
    ('PHI', 2025, 64, 12, 977, 386, 94, 26, 68, 80, 54, 11, 36, 91,
        143, 320, 67, 180, 33, 39, 0.572, 0.552, 0.161, 12.1, 1.7, -1.3, 0.2);
