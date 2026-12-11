-- https://www.nba.com/stats/player/1641748
-- https://www.basketball-reference.com/players/j/jacksan01.html
-- https://www.salaryswish.com/players/andre-jackson-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'andre-jackson-jr', 1641748, 'Andre Jackson Jr.', 'SG', NULL,
    78, 209, '2001-11-13', 'USA', 'Connecticut', 'Connecticut',
    2023, 36, 3, '44', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2023, 57, 8, 572, 125, 113, 43, 70, 50, 16, 6, 28, 92,
        50, 100, 17, 46, 8, 11, 0.596, 0.585, 0.100, 8.5, 1, -3.6, -0.2),
    ('MIL', 2024, 67, 43, 980, 230, 182, 65, 117, 83, 34, 14, 58, 114,
        94, 197, 30, 76, 12, 24, 0.554, 0.553, 0.119, 8.6, 1.2, -3.4, -0.3),
    ('MIL', 2025, 48, 1, 408, 113, 72, 25, 47, 43, 19, 4, 31, 43,
        39, 119, 15, 60, 20, 32, 0.425, 0.391, 0.178, 6.8, -0.4, -7.1, -0.5);
