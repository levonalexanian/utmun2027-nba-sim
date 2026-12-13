-- https://www.nba.com/stats/player/204001
-- https://www.basketball-reference.com/players/p/porzikr01.html
-- https://www.salaryswish.com/players/kristaps-porzingis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kristaps-porzingis', 204001, 'Kristaps Porziņģis', 'C', 'PF',
    86, 240, '1995-08-02', 'Latvia', 'Cajasol Sevilla',
    2015, 4, 10, '7', 30731707
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 51, 51, 1481, 1030, 411, 102, 309, 119, 37, 84, 81, 137,
        352, 767, 78, 252, 248, 286, 0.577, 0.510, 0.295, 23.7, 5.6, 3.9, 2.2),
    ('DAL', 2021, 34, 34, 1002, 654, 261, 64, 197, 69, 25, 59, 53, 88,
        229, 508, 49, 173, 147, 170, 0.561, 0.499, 0.286, 21.8, 3.4, 3, 1.3),
    ('WAS', 2021, 17, 17, 479, 376, 150, 38, 112, 50, 12, 25, 28, 49,
        123, 259, 29, 79, 101, 116, 0.606, 0.531, 0.314, 27.7, 2.2, 5.7, 0.9),
    ('WAS', 2022, 65, 65, 2120, 1505, 546, 114, 432, 174, 58, 100, 137, 196,
        507, 1018, 137, 356, 354, 416, 0.627, 0.565, 0.274, 23.1, 7.7, 4.3, 3.4),
    ('BOS', 2023, 57, 57, 1690, 1145, 409, 97, 312, 115, 42, 111, 89, 156,
        388, 752, 110, 293, 259, 302, 0.647, 0.589, 0.251, 23.2, 7.9, 5.1, 3),
    ('BOS', 2024, 42, 42, 1210, 818, 284, 68, 216, 87, 31, 63, 53, 116,
        277, 574, 103, 250, 161, 199, 0.618, 0.572, 0.259, 22.3, 5.3, 4.7, 2.1),
    ('TOT', 2025, 32, 23, 769, 533, 167, 40, 127, 81, 18, 38, 41, 92,
        173, 388, 54, 160, 133, 158, 0.582, 0.515, 0.273, 19.6, 2.4, 1.9, 0.8),
    ('ATL', 2025, 17, 12, 413, 291, 87, 21, 66, 46, 9, 22, 16, 54,
        96, 210, 31, 86, 68, 81, 0.592, 0.531, 0.264, 20.6, 1.5, 3.7, 0.6),
    ('GSW', 2025, 15, 11, 356, 242, 80, 19, 61, 35, 9, 16, 25, 38,
        77, 178, 23, 74, 65, 77, 0.571, 0.497, 0.283, 18.4, 0.8, -0.2, 0.2);
