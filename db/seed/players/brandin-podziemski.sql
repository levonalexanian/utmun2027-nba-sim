-- https://www.nba.com/stats/player/1641764
-- https://www.basketball-reference.com/players/p/podzibr01.html
-- https://www.salaryswish.com/players/brandin-podziemski

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brandin-podziemski', 1641764, 'Brandin Podziemski', 'SG', NULL,
    76, 205, '2003-02-25', 'USA', 'Santa Clara', 'Santa Clara',
    2023, 19, 3, '2', 3687960
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2023, 74, 28, 1968, 682, 427, 118, 309, 273, 61, 14, 88, 122,
        271, 597, 90, 234, 50, 79, 0.540, 0.529, 0.154, 13, 4.1, -0.1, 0.9),
    ('GSW', 2024, 64, 33, 1716, 747, 325, 65, 260, 220, 69, 13, 75, 95,
        280, 629, 115, 309, 72, 95, 0.557, 0.537, 0.183, 14.4, 4.2, 0.7, 1.2),
    ('GSW', 2025, 82, 43, 2333, 1133, 419, 72, 347, 304, 88, 15, 131, 136,
        394, 866, 153, 412, 192, 241, 0.583, 0.543, 0.201, 15, 5.1, 0.2, 1.3);
