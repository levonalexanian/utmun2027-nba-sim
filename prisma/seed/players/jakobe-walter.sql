-- https://www.basketball-reference.com/players/w/walteja01.html
-- https://www.nba.com/stats/player/1642266
-- https://www.salaryswish.com/players/jakobe-walter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jakobe-walter', 1642266, 'Ja''Kobe Walter', 'SG', NULL,
    76, 180, '2004-09-04', 'USA', 'Baylor', 'Baylor',
    2024, 19, 2, '14', 3538160
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2024, 52, 18, 1103, 449, 160, 59, 101, 81, 43, 10, 50, 95,
        159, 393, 65, 186, 66, 83, 0.523, 0.487, 0.182, 10.8, 1.2, -3.0, -0.3),
    ('TOR', 2025, 72, 19, 1474, 541, 185, 56, 129, 86, 73, 14, 37, 162,
        180, 404, 110, 269, 71, 90, 0.610, 0.582, 0.140, 11.8, 3.7, -0.3, 0.6);
