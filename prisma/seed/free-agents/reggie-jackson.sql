-- https://www.nba.com/stats/player/202704
-- https://www.basketball-reference.com/players/j/jacksre01.html
-- https://www.salaryswish.com/players/reggie-jackson
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'reggie-jackson', 202704, 'Reggie Jackson', 'PG', 'SG',
    74, 208, '1990-04-16', 'USA', 'Boston College', NULL,
    2011, 24, 14, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 75, 75, 2337, 1263, 271, 39, 232, 359, 55, 15, 173, 159,
        479, 1222, 167, 512, 138, 163, 0.4881, 0.4603, 0.276, 12.1, 0.4, -3, -0.6),
    ('TOT', 2022, 68, 40, 1657, 693, 144, 25, 119, 233, 47, 6, 115, 114,
        263, 640, 96, 288, 71, 78, 0.5139, 0.4859, 0.208, 10, 0.6, -3.9, -0.8),
    ('DEN', 2022, 16, 2, 319, 127, 28, 3, 25, 50, 9, 1, 19, 22,
        49, 128, 19, 68, 10, 12, 0.4764, 0.4570, 0.208, 9, 0.1, -5.1, -0.3),
    ('LAC', 2022, 52, 38, 1338, 566, 116, 22, 94, 183, 38, 5, 96, 92,
        214, 512, 77, 220, 61, 66, 0.5231, 0.4932, 0.208, 10.3, 0.6, -3.7, -0.6),
    ('DEN', 2023, 82, 23, 1817, 833, 155, 33, 122, 308, 44, 13, 106, 149,
        326, 756, 102, 284, 79, 98, 0.5212, 0.4987, 0.217, 11.7, 2.1, -3.2, -0.6),
    ('PHI', 2024, 31, 1, 384, 136, 42, 8, 34, 45, 16, 3, 17, 34,
        52, 133, 25, 74, 7, 9, 0.4965, 0.4850, 0.175, 9.8, 0.1, -4, -0.2);
