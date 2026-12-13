-- https://www.nba.com/stats/player/1630173
-- https://www.basketball-reference.com/players/a/achiupr01.html
-- https://www.salaryswish.com/players/precious-achiuwa

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'precious-achiuwa', 1630173, 'Precious Achiuwa', 'C', 'PF',
    80, 243, '1999-09-19', 'Nigeria', 'Memphis', 'Memphis',
    2020, 20, 6, '9', 2453285
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 73, 28, 1725, 664, 473, 146, 327, 82, 37, 41, 84, 151,
        265, 603, 56, 156, 78, 131, 0.503, 0.486, 0.185, 12.7, 2.5, -2.6, -0.2),
    ('TOR', 2022, 55, 12, 1140, 508, 328, 100, 228, 50, 31, 30, 59, 102,
        196, 404, 29, 108, 87, 124, 0.554, 0.521, 0.194, 15.2, 2.2, -2.3, -0.1),
    ('TOT', 2023, 74, 18, 1624, 565, 487, 191, 296, 97, 46, 68, 83, 143,
        235, 469, 26, 97, 69, 112, 0.545, 0.529, 0.159, 14.6, 3.4, -1.4, 0.2),
    ('NYK', 2023, 49, 18, 1187, 372, 351, 141, 210, 53, 30, 56, 54, 103,
        157, 299, 13, 50, 45, 70, 0.564, 0.547, 0.140, 14.5, 3, -1.4, 0.2),
    ('TOR', 2023, 25, 0, 437, 193, 136, 50, 86, 44, 16, 12, 29, 40,
        78, 170, 13, 47, 24, 42, 0.512, 0.497, 0.212, 15, 0.4, -1.6, 0),
    ('NYK', 2024, 57, 10, 1170, 379, 317, 101, 216, 55, 47, 42, 45, 81,
        164, 327, 10, 36, 41, 69, 0.530, 0.517, 0.149, 13.6, 2.3, -1.9, 0),
    ('SAC', 2025, 73, 57, 1745, 736, 492, 177, 315, 101, 65, 50, 65, 123,
        316, 598, 27, 97, 77, 139, 0.558, 0.551, 0.176, 16.2, 2.9, -1.6, 0.2);
