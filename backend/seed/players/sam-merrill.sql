-- https://www.nba.com/stats/player/1630241
-- https://www.basketball-reference.com/players/m/merrisa01.html
-- https://www.salaryswish.com/players/sam-merrill

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'sam-merrill', 1630241, 'Sam Merrill', 'SG', NULL,
    76, 205, '1996-05-15', 'USA', 'Utah State', 'Utah State',
    2020, 60, 6, '5', 8482144
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 6, 0, 58, 25, 7, 1, 6, 4, 0, 0, 2, 3,
        8, 24, 7, 23, 2, 4, 0.485, 0.479, 0.196, 7.5, 0, -5.6, -0.1),
    ('CLE', 2022, 5, 0, 59, 25, 9, 0, 9, 5, 4, 0, 0, 3,
        9, 22, 5, 18, 2, 2, 0.546, 0.523, 0.173, 15.5, 0.2, 1.2, 0),
    ('CLE', 2023, 61, 1, 1069, 485, 120, 22, 98, 108, 19, 4, 19, 72,
        158, 393, 143, 354, 26, 28, 0.598, 0.584, 0.175, 13.1, 2.8, 0.5, 0.7),
    ('CLE', 2024, 71, 4, 1401, 509, 157, 38, 119, 108, 53, 14, 35, 124,
        172, 424, 137, 368, 28, 29, 0.583, 0.567, 0.143, 11.1, 3.3, 0.3, 0.8),
    ('CLE', 2025, 52, 38, 1377, 663, 133, 28, 105, 125, 33, 7, 42, 127,
        223, 484, 158, 375, 59, 69, 0.644, 0.624, 0.170, 13.6, 3.7, 0.1, 0.7);
