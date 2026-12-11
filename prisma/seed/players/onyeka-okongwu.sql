-- https://www.nba.com/stats/player/1630168?PerMode=Totals
-- https://www.basketball-reference.com/players/o/okongon01.html
-- https://www.salaryswish.com/players/onyeka-okongwu

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'onyeka-okongwu', 1630168, 'Onyeka Okongwu', 'C', 'PF',
    82, 240, '2000-12-11', 'USA', 'Southern California', 'Southern California',
    2020, 6, 6, '17', 15000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 48, 6, 992, 392, 283, 115, 168, 53, 31, 60, 44, 149,
        156, 226, 0, 0, 80, 110, 0.714, 0.690, 0.140, 19.8, 4.2, 0.8, 0.7),
    ('ATL', 2022, 80, 18, 1849, 791, 576, 217, 359, 81, 56, 107, 81, 251,
        317, 497, 4, 13, 153, 196, 0.678, 0.642, 0.151, 19.4, 7.1, 0.8, 1.3),
    ('ATL', 2023, 55, 8, 1405, 561, 376, 145, 231, 74, 26, 60, 45, 162,
        223, 365, 23, 69, 92, 116, 0.674, 0.642, 0.137, 16.9, 4.5, -0.4, 0.5),
    ('ATL', 2024, 74, 40, 2064, 988, 660, 220, 440, 168, 69, 68, 90, 193,
        388, 684, 48, 148, 164, 216, 0.634, 0.602, 0.173, 19.0, 7.2, 1.3, 1.7),
    ('ATL', 2025, 74, 63, 2297, 1123, 562, 140, 422, 231, 82, 79, 127, 243,
        413, 860, 144, 383, 153, 202, 0.592, 0.564, 0.195, 15.9, 6.0, 0.7, 1.6);
