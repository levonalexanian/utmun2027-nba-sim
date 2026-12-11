-- https://www.nba.com/stats/player/1629646
-- https://www.basketball-reference.com/players/b/bassech01.html
-- https://www.salaryswish.com/players/charles-bassey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'charles-bassey', 1629646, 'Charles Bassey', 'C', NULL,
    82, 230, '2000-10-28', 'Nigeria', 'Western Kentucky', 'Western Kentucky',
    2021, 53, 5, '28', 820486
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 23, 0, 168, 69, 62, 22, 40, 7, 5, 17, 8, 32,
        30, 47, 0, 4, 9, 12, 0.660, 0.638, 0.161, 21.5, 0.8, 1.7, 0.2),
    ('SAS', 2022, 35, 2, 508, 199, 193, 75, 118, 48, 16, 33, 41, 74,
        87, 135, 3, 8, 22, 37, 0.658, 0.656, 0.156, 18.8, 1.3, 0.7, 0.3),
    ('SAS', 2023, 19, 0, 205, 63, 76, 23, 53, 21, 8, 17, 15, 31,
        29, 40, 0, 1, 5, 6, 0.739, 0.725, 0.119, 17.7, 0.7, 1.3, 0.2),
    ('SAS', 2024, 36, 1, 376, 157, 152, 56, 96, 17, 14, 30, 23, 50,
        68, 117, 0, 0, 21, 33, 0.597, 0.581, 0.175, 19, 1.1, -1.1, 0.1),
    ('TOT', 2025, 13, 0, 153, 76, 57, 23, 34, 7, 4, 11, 6, 19,
        31, 47, 0, 0, 14, 20, 0.681, 0.660, 0.172, 22.7, 0.7, 1.9, 0.2),
    ('BOS', 2025, 5, 0, 17, 14, 6, 4, 2, 0, 1, 2, 1, 3,
        6, 7, 0, 0, 2, 4, 0.799, 0.857, 0.249, 38.5, 0.1, 10.3, 0.1),
    ('GSW', 2025, 5, 0, 100, 53, 36, 12, 24, 5, 2, 7, 4, 11,
        21, 31, 0, 0, 11, 13, 0.722, 0.677, 0.173, 23.2, 0.5, 2.2, 0.1),
    ('MEM', 2025, 2, 0, 31, 7, 15, 7, 8, 2, 1, 1, 1, 5,
        3, 8, 0, 0, 1, 3, 0.376, 0.375, 0.138, 12.6, 0, -4.4, 0),
    ('PHI', 2025, 1, 0, 5, 2, 0, 0, 0, 0, 0, 1, 0, 0,
        1, 1, 0, 0, 0, 0, 1.000, 1.000, 0.084, 21.3, 0, 7, 0);
