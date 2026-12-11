-- https://www.nba.com/stats/player/1631323?PerMode=Totals
-- https://www.basketball-reference.com/players/f/fontesi01.html
-- https://www.salaryswish.com/players/simone-fontecchio
-- https://basketball.realgm.com/nba/draft/past_drafts/2017

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'simone-fontecchio', 1631323, 'Simone Fontecchio', 'SF', NULL,
    79, 209, '1995-12-09', 'Italy', 'Baskonia',
    2017, NULL, 4, '0', 8307692
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2022, 52, 6, 766, 328, 86, 31, 55, 42, 15, 8, 39, 62,
        115, 312, 63, 191, 35, 44, 0.495, 0.470, 0.202, 8.0, -0.1, -5.2, -0.6),
    ('TOT', 2023, 66, 43, 1644, 692, 246, 64, 182, 101, 44, 23, 68, 110,
        252, 548, 134, 334, 54, 66, 0.600, 0.582, 0.165, 12.1, 2.1, -1.0, 0.4),
    ('UTA', 2023, 50, 34, 1160, 445, 176, 52, 124, 73, 30, 18, 51, 81,
        161, 358, 91, 233, 32, 40, 0.592, 0.577, 0.154, 11.2, 1.3, -1.6, 0.1),
    ('DET', 2023, 16, 9, 484, 247, 70, 12, 58, 28, 14, 5, 17, 29,
        91, 190, 43, 101, 22, 26, 0.613, 0.592, 0.192, 14.4, 0.8, 0.6, 0.3),
    ('DET', 2024, 75, 0, 1237, 446, 215, 52, 163, 65, 31, 12, 54, 95,
        150, 373, 76, 227, 70, 84, 0.544, 0.504, 0.158, 9.7, 1.6, -2.9, -0.3),
    ('MIA', 2025, 70, 9, 1172, 597, 211, 56, 155, 101, 37, 9, 49, 104,
        194, 471, 123, 328, 86, 102, 0.579, 0.542, 0.196, 13.8, 2.6, 0.5, 0.7);
