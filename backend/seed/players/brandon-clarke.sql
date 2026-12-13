-- https://www.nba.com/stats/player/1629634
-- https://www.basketball-reference.com/players/c/clarkbr01.html
-- https://www.salaryswish.com/players/brandon-clarke

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brandon-clarke', 1629634, 'Brandon Clarke', 'PF', NULL,
    80, 215, '1996-09-19', 'Canada', 'Gonzaga', 'Gonzaga',
    2019, 21, 7, '15', 12500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 64, 1, 1246, 666, 342, 135, 207, 86, 39, 68, 34, 122,
        288, 447, 5, 22, 85, 130, 0.660, 0.650, 0.177, 23.7, 6.3, 4.2, 2),
    ('MEM', 2022, 56, 8, 1090, 558, 310, 92, 218, 72, 34, 37, 55, 131,
        229, 349, 1, 6, 99, 137, 0.682, 0.658, 0.177, 20, 4.5, 2.5, 1.3),
    ('MEM', 2023, 6, 1, 134, 68, 32, 13, 19, 9, 5, 6, 3, 8,
        33, 59, 1, 6, 1, 7, 0.548, 0.568, 0.208, 18.9, 0.3, 1, 0.1),
    ('MEM', 2024, 64, 18, 1207, 534, 326, 127, 199, 66, 52, 36, 41, 145,
        236, 380, 1, 17, 61, 87, 0.638, 0.622, 0.153, 17.6, 4.4, 0.8, 0.9),
    ('MEM', 2025, 2, 2, 20, 8, 6, 4, 2, 1, 2, 0, 0, 5,
        3, 9, 0, 0, 2, 4, 0.372, 0.333, 0.224, 12.3, 0, -4.9, 0);
