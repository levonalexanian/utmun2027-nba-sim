-- https://www.nba.com/stats/player/1626172
-- https://www.basketball-reference.com/players/l/looneke01.html
-- https://www.salaryswish.com/players/kevon-looney

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kevon-looney', 1626172, 'Kevon Looney', 'C', NULL,
    81, 222, '1996-02-06', 'USA', 'UCLA', 'UCLA',
    2015, 30, 11, '55', 8000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 82, 80, 1732, 491, 596, 208, 388, 165, 50, 52, 67, 215,
        208, 364, 0, 1, 75, 125, 0.586, 0.571, 0.122, 15.7, 6.8, 0.9, 1.3),
    ('GSW', 2022, 82, 70, 1958, 578, 760, 274, 486, 207, 52, 50, 45, 225,
        242, 384, 0, 1, 94, 155, 0.639, 0.630, 0.106, 17.8, 8.7, 2.1, 2),
    ('GSW', 2023, 74, 36, 1194, 334, 419, 143, 276, 133, 28, 29, 50, 155,
        139, 233, 0, 1, 56, 83, 0.620, 0.597, 0.113, 15.1, 4, 0.6, 0.8),
    ('GSW', 2024, 76, 6, 1142, 344, 462, 185, 277, 118, 46, 37, 39, 154,
        143, 278, 2, 5, 56, 99, 0.535, 0.518, 0.133, 17, 4.3, 0.3, 0.7),
    ('NOP', 2025, 21, 8, 307, 59, 118, 48, 70, 34, 9, 10, 9, 34,
        25, 60, 2, 13, 7, 10, 0.458, 0.433, 0.099, 13.6, 0.7, -1.8, 0);
