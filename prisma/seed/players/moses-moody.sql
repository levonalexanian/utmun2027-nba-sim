-- https://www.nba.com/stats/player/1630541
-- https://www.basketball-reference.com/players/m/moodymo01.html
-- https://www.salaryswish.com/players/moses-moody

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'moses-moody', 1630541, 'Moses Moody', 'SG', NULL,
    77, 211, '2002-05-31', 'USA', 'Arkansas', 'Arkansas',
    2021, 14, 5, '4', 11574075
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 52, 11, 607, 228, 80, 17, 63, 23, 7, 10, 13, 43,
        80, 183, 40, 110, 28, 36, 0.573, 0.546, 0.152, 10.5, 1.3, -2.5, -0.1),
    ('GSW', 2022, 63, 3, 817, 302, 105, 28, 77, 51, 18, 7, 34, 54,
        108, 227, 49, 135, 37, 53, 0.603, 0.584, 0.146, 10.3, 1.3, -2.6, -0.1),
    ('GSW', 2023, 66, 9, 1156, 533, 196, 65, 131, 57, 42, 24, 44, 90,
        194, 420, 72, 200, 73, 93, 0.578, 0.548, 0.184, 13.7, 2.4, -0.1, 0.6),
    ('GSW', 2024, 74, 34, 1649, 724, 189, 52, 137, 96, 59, 31, 54, 116,
        246, 568, 126, 337, 106, 133, 0.578, 0.544, 0.174, 12.4, 3.5, -0.9, 0.5),
    ('GSW', 2025, 60, 49, 1540, 728, 200, 51, 149, 98, 58, 34, 57, 122,
        245, 557, 151, 377, 87, 113, 0.600, 0.575, 0.183, 13.5, 3.1, -0.1, 0.7);
