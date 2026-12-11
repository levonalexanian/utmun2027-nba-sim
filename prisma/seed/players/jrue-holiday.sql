-- https://www.nba.com/stats/player/201950
-- https://www.basketball-reference.com/players/h/holidjr01.html
-- https://www.salaryswish.com/players/jrue-holiday

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jrue-holiday', 201950, 'Jrue Holiday', 'PG', 'SG',
    76, 220, '1990-06-12', 'USA', 'UCLA', 'UCLA',
    2009, 17, 17, '5', 32400000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 67, 64, 2207, 1225, 301, 69, 232, 457, 108, 29, 183, 133,
        478, 954, 132, 321, 137, 180, 0.593, 0.570, 0.235, 19.8, 6.9, 3.2, 2.9),
    ('MIL', 2022, 67, 65, 2183, 1290, 341, 79, 262, 495, 79, 25, 197, 116,
        490, 1023, 158, 411, 152, 177, 0.586, 0.556, 0.250, 19.2, 6.7, 3.1, 2.8),
    ('BOS', 2023, 69, 69, 2263, 860, 373, 84, 289, 333, 61, 53, 124, 108,
        331, 689, 138, 322, 60, 72, 0.597, 0.581, 0.163, 14.4, 6.3, 2.1, 2.4),
    ('BOS', 2024, 62, 62, 1896, 686, 265, 76, 189, 239, 66, 27, 77, 101,
        254, 573, 108, 306, 70, 77, 0.565, 0.538, 0.158, 13.5, 5.1, 0.7, 1.3),
    ('POR', 2025, 53, 51, 1560, 865, 245, 71, 174, 322, 54, 6, 146, 78,
        320, 709, 137, 362, 88, 105, 0.573, 0.548, 0.235, 16.4, 3.6, 1.9, 1.6);
