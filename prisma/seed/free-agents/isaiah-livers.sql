-- https://www.nba.com/stats/player/1630587
-- https://www.basketball-reference.com/players/l/liveris01.html
-- https://www.salaryswish.com/players/isaiah-livers
-- https://www.nba.com/news/2026-free-agency-options-and-qualifying-offers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'isaiah-livers', 1630587, 'Isaiah Livers', 'PF', 'SF',
    78, 232, '1998-07-28', 'USA', 'Michigan', NULL,
    2021, 42, 4, 636434
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 19, 5, 383, 121, 57, 15, 42, 21, 13, 7, 15, 37,
        41, 90, 27, 64, 12, 14, 0.6292, 0.6056, 0.124, 11.1, 0.7, -1.5, 0),
    ('DET', 2022, 52, 22, 1199, 346, 143, 28, 115, 41, 28, 28, 30, 103,
        120, 288, 74, 203, 32, 39, 0.5669, 0.5451, 0.119, 8.4, 1, -2.4, -0.1),
    ('DET', 2023, 23, 6, 469, 114, 48, 15, 33, 25, 13, 5, 16, 43,
        40, 116, 22, 77, 12, 18, 0.4600, 0.4397, 0.127, 5.1, -0.1, -6.5, -0.5),
    ('PHX', 2025, 36, 0, 347, 65, 61, 19, 42, 21, 13, 8, 12, 28,
        22, 64, 12, 40, 9, 12, 0.4691, 0.4375, 0.099, 7.6, 0.4, -2.5, 0);
