-- https://www.nba.com/stats/player/1641842
-- https://www.basketball-reference.com/players/h/hollaro01.html
-- https://www.salaryswish.com/players/ron-holland-ii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ron-holland', 1641842, 'Ronald Holland II', 'SF', NULL,
    80, 206, '2005-07-07', 'USA', NULL, 'NBA G League Ignite',
    2024, 5, 2, '5', 8557280
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2024, 81, 2, 1266, 522, 218, 40, 178, 82, 49, 17, 72, 141,
        197, 416, 36, 151, 92, 122, 0.556, 0.517, 0.181, 11.1, 1.8, -3, -0.3),
    ('DET', 2025, 78, 5, 1551, 640, 315, 83, 232, 95, 92, 27, 96, 183,
        235, 544, 50, 198, 120, 149, 0.525, 0.478, 0.189, 11.7, 2.8, -2, 0);
