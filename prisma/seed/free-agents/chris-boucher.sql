-- https://www.nba.com/stats/player/1628449
-- https://www.basketball-reference.com/players/b/bouchch01.html
-- https://www.salaryswish.com/players/chris-boucher
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'chris-boucher', 1628449, 'Chris Boucher', 'PF', 'SF',
    80, 200, '1993-01-11', 'Saint Lucia', 'New Mexico Junior College, Northwest College, Oregon', NULL,
    NULL, NULL, 9, 3287409
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 80, 9, 1690, 754, 494, 179, 315, 25, 49, 75, 42, 174,
        268, 577, 68, 229, 150, 193, 0.5696, 0.5234, 0.178, 17.9, 6, 0.1, 0.9),
    ('TOR', 2022, 76, 0, 1523, 712, 421, 157, 264, 29, 47, 64, 41, 143,
        261, 529, 62, 189, 128, 168, 0.5905, 0.5520, 0.18, 18, 5, -0.1, 0.7),
    ('TOR', 2023, 50, 0, 705, 322, 207, 62, 145, 23, 14, 24, 28, 68,
        110, 217, 31, 94, 71, 92, 0.6253, 0.5783, 0.173, 16, 1.7, -1.7, 0.1),
    ('TOR', 2024, 50, 0, 862, 502, 224, 70, 154, 33, 24, 25, 29, 68,
        182, 370, 70, 193, 68, 87, 0.6148, 0.5865, 0.212, 18.7, 2.7, 2.3, 0.9),
    ('BOS', 2025, 9, 0, 94, 21, 18, 2, 16, 3, 5, 7, 1, 17,
        8, 25, 2, 15, 3, 4, 0.3924, 0.3600, 0.128, 7.7, 0.1, -3.1, 0);
