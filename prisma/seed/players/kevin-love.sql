-- https://www.nba.com/stats/player/201567
-- https://www.basketball-reference.com/players/l/loveke01.html
-- https://www.salaryswish.com/players/kevin-love

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kevin-love', 201567, 'Kevin Love', 'PF', 'C',
    82, 251, '1988-09-07', 'USA', 'UCLA', 'UCLA',
    2008, 5, 18, '42', 4150000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 74, 4, 1665, 1007, 536, 87, 449, 160, 26, 18, 98, 101,
        327, 761, 187, 477, 166, 198, 0.594, 0.553, 0.251, 19.6, 5.7, 4.5, 2.7),
    ('TOT', 2022, 62, 20, 1239, 509, 399, 59, 340, 116, 16, 12, 70, 97,
        165, 424, 99, 296, 80, 91, 0.548, 0.506, 0.192, 13.1, 2.6, 0.6, 0.8),
    ('CLE', 2022, 41, 3, 821, 347, 280, 42, 238, 76, 7, 7, 47, 65,
        111, 285, 69, 195, 56, 63, 0.555, 0.511, 0.196, 13.6, 1.9, 1.4, 0.7),
    ('MIA', 2022, 21, 17, 419, 162, 119, 17, 102, 40, 9, 5, 23, 32,
        54, 139, 30, 101, 24, 28, 0.535, 0.496, 0.185, 12.3, 0.7, -1.1, 0.1),
    ('MIA', 2023, 55, 5, 924, 485, 338, 59, 279, 115, 18, 10, 48, 97,
        158, 359, 84, 244, 85, 108, 0.597, 0.557, 0.219, 18.5, 3.3, 3.6, 1.3),
    ('MIA', 2024, 23, 9, 251, 122, 94, 22, 72, 22, 15, 4, 14, 21,
        41, 115, 24, 67, 16, 23, 0.488, 0.461, 0.246, 16.2, 0.4, 0.4, 0.2),
    ('UTA', 2025, 37, 5, 613, 248, 215, 55, 160, 67, 14, 9, 30, 54,
        79, 199, 53, 142, 37, 44, 0.568, 0.530, 0.166, 14.7, 1.1, 0.2, 0.3);
