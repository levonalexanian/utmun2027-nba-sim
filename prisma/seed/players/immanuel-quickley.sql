-- https://www.basketball-reference.com/players/q/quickim01.html
-- https://www.nba.com/stats/player/1630193
-- https://www.salaryswish.com/players/immanuel-quickley

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'immanuel-quickley', 1630193, 'Immanuel Quickley', 'PG', NULL,
    74, 190, '1999-06-17', 'USA', 'Kentucky', 'Kentucky',
    2020, 25, 6, '5', 32500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 78, 3, 1802, 882, 247, 31, 216, 275, 54, 3, 99, 167,
        284, 724, 137, 396, 177, 201, 0.543, 0.487, 0.222, 14.6, 4.2, 0.2, 1.0),
    ('NYK', 2022, 81, 21, 2344, 1209, 337, 58, 279, 279, 80, 14, 100, 166,
        419, 936, 168, 454, 203, 248, 0.578, 0.537, 0.209, 16.3, 6.7, 1.7, 2.1),
    ('TOT', 2023, 68, 38, 1985, 1156, 259, 17, 242, 331, 50, 10, 101, 119,
        388, 894, 171, 433, 209, 245, 0.577, 0.530, 0.238, 16.7, 4.7, 1.3, 1.7),
    ('NYK', 2023, 30, 0, 720, 450, 77, 5, 72, 74, 16, 3, 31, 44,
        152, 335, 64, 162, 82, 94, 0.598, 0.549, 0.244, 17.1, 2.2, 2.5, 0.8),
    ('TOR', 2023, 38, 38, 1265, 706, 182, 12, 170, 257, 34, 7, 70, 75,
        236, 559, 107, 271, 127, 151, 0.564, 0.518, 0.235, 16.5, 2.5, 0.6, 0.8),
    ('TOR', 2024, 33, 33, 918, 564, 117, 16, 101, 191, 23, 4, 58, 61,
        184, 438, 85, 225, 111, 128, 0.570, 0.517, 0.251, 17.5, 2.5, 2.2, 1.0),
    ('TOR', 2025, 70, 70, 2231, 1150, 282, 38, 244, 415, 92, 5, 102, 141,
        401, 905, 178, 476, 170, 207, 0.577, 0.541, 0.211, 16.6, 6.5, 2.4, 2.5);
