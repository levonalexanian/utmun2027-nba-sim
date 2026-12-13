-- https://www.nba.com/stats/player/1630194
-- https://www.basketball-reference.com/players/r/reedpa01.html
-- https://www.salaryswish.com/players/paul-reed

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'paul-reed', 1630194, 'Paul Reed', 'C', NULL,
    81, 210, '1999-06-14', 'USA', 'DePaul', 'DePaul',
    2020, 58, 6, '7', 5335894
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 38, 2, 302, 116, 92, 44, 48, 16, 33, 14, 10, 57,
        54, 96, 2, 8, 6, 14, 0.568, 0.573, 0.167, 21.4, 1.3, 2.1, 0.3),
    ('PHI', 2022, 69, 2, 755, 287, 262, 112, 150, 27, 46, 51, 45, 123,
        124, 209, 1, 6, 38, 51, 0.620, 0.596, 0.164, 19.2, 2.8, -0.1, 0.4),
    ('PHI', 2023, 82, 24, 1590, 600, 488, 193, 295, 109, 67, 84, 67, 198,
        259, 480, 21, 57, 61, 85, 0.580, 0.561, 0.159, 17.4, 5.1, 0.4, 0.9),
    ('DET', 2024, 45, 0, 438, 184, 123, 40, 83, 44, 39, 25, 26, 75,
        72, 142, 8, 28, 32, 42, 0.573, 0.535, 0.180, 18.6, 1.6, 2.9, 0.5),
    ('DET', 2025, 65, 11, 901, 504, 294, 130, 164, 80, 57, 60, 58, 120,
        209, 339, 13, 40, 73, 110, 0.650, 0.636, 0.206, 24.2, 4.5, 5.3, 1.6);
