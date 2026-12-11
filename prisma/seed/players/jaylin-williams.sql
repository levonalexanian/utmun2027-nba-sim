-- https://www.nba.com/stats/player/1631119
-- https://www.basketball-reference.com/players/w/willija07.html
-- https://www.salaryswish.com/players/jaylin-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaylin-williams', 1631119, 'Jaylin Williams', 'PF', NULL,
    81, 240, '2002-06-29', 'USA', 'Arkansas', 'Arkansas',
    2022, 34, 4, '6', 8450704
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2022, 49, 36, 914, 288, 241, 44, 197, 76, 28, 12, 37, 111,
        102, 234, 46, 113, 38, 54, 0.559, 0.534, 0.135, 11.2, 1.9, -1.7, 0.1),
    ('OKC', 2023, 69, 1, 897, 276, 234, 36, 198, 110, 28, 27, 34, 98,
        95, 228, 53, 144, 33, 41, 0.561, 0.533, 0.135, 12.7, 2.4, 1.1, 0.7),
    ('OKC', 2024, 47, 9, 784, 278, 262, 48, 214, 120, 22, 29, 35, 79,
        97, 221, 61, 153, 23, 30, 0.594, 0.577, 0.146, 16.4, 3.3, 4.3, 1.2),
    ('OKC', 2025, 65, 11, 1277, 469, 358, 32, 326, 158, 31, 42, 67, 127,
        149, 352, 98, 256, 73, 92, 0.597, 0.562, 0.156, 13.8, 4.1, 2.7, 1.5);
