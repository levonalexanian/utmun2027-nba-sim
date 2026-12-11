-- https://www.nba.com/stats/player/1630208
-- https://www.basketball-reference.com/players/r/richani01.html
-- https://www.salaryswish.com/players/nick-richards

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nick-richards', 1630208, 'Nick Richards', 'C', NULL,
    83, 245, '1997-11-29', 'Jamaica', 'Kentucky', 'Kentucky',
    2020, 42, 6, '13', 5000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 50, 5, 367, 150, 86, 34, 52, 13, 9, 21, 24, 51,
        60, 90, 0, 0, 30, 43, 0.689, 0.667, 0.154, 15.9, 1, -2.8, -0.1),
    ('CHA', 2022, 65, 9, 1217, 532, 416, 147, 269, 38, 11, 71, 59, 154,
        197, 313, 1, 1, 137, 183, 0.676, 0.631, 0.156, 18.3, 4.2, -1.3, 0.2),
    ('CHA', 2023, 67, 51, 1759, 652, 539, 172, 367, 54, 26, 74, 73, 176,
        260, 376, 0, 1, 132, 179, 0.717, 0.691, 0.133, 16.7, 5.1, -2.3, -0.1),
    ('TOT', 2024, 57, 43, 1256, 529, 466, 148, 318, 49, 14, 55, 81, 141,
        205, 347, 0, 2, 119, 160, 0.634, 0.591, 0.173, 16.6, 3, -3.3, -0.4),
    ('CHA', 2024, 21, 9, 440, 187, 158, 51, 107, 28, 7, 26, 33, 48,
        64, 114, 0, 1, 59, 87, 0.614, 0.561, 0.179, 17.2, 1.1, -2, 0),
    ('PHX', 2024, 36, 34, 816, 342, 308, 97, 211, 21, 7, 29, 48, 93,
        141, 233, 0, 1, 60, 73, 0.645, 0.605, 0.170, 16.3, 1.9, -3.9, -0.4),
    ('TOT', 2025, 48, 6, 701, 276, 243, 77, 166, 16, 10, 32, 59, 88,
        103, 201, 5, 18, 65, 101, 0.562, 0.525, 0.182, 11.9, 0.6, -6.1, -0.7),
    ('PHX', 2025, 28, 2, 254, 89, 91, 35, 56, 8, 4, 14, 25, 39,
        35, 71, 0, 0, 19, 28, 0.534, 0.493, 0.181, 11.4, 0.2, -6.8, -0.3),
    ('CHI', 2025, 20, 4, 447, 187, 152, 42, 110, 8, 6, 18, 34, 49,
        68, 130, 5, 18, 46, 73, 0.577, 0.542, 0.183, 12.2, 0.4, -5.8, -0.4);
