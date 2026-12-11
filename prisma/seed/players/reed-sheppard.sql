-- https://www.nba.com/stats/player/1642263
-- https://www.basketball-reference.com/players/s/sheppre01.html
-- https://www.salaryswish.com/players/reed-sheppard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'reed-sheppard', 1642263, 'Reed Sheppard', 'SG', 'PG',
    74, 185, '2004-06-24', 'USA', 'Kentucky', 'Kentucky',
    2024, 3, 2, '15', 10603560
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2024, 52, 3, 654, 229, 78, 16, 62, 75, 35, 17, 37, 53,
        84, 239, 48, 142, 13, 16, 0.465, 0.452, 0.178, 9.7, 0.8, -1.7, 0.1),
    ('HOU', 2025, 82, 21, 2147, 1110, 238, 28, 210, 277, 122, 54, 123, 166,
        407, 946, 227, 576, 69, 86, 0.564, 0.550, 0.217, 15.7, 5.9, 2.7, 2.5);
