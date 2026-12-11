-- https://www.nba.com/stats/player/1631111
-- https://www.basketball-reference.com/players/m/moorewe01.html
-- https://www.salaryswish.com/players/wendell-moore-jr
-- https://www.nba.com/news/2026-free-agency-options-and-qualifying-offers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'wendell-moore-jr', 1631111, 'Wendell Moore Jr.', 'SG', NULL,
    77, 215, '2001-09-18', 'USA', 'Duke', NULL,
    2022, 26, 4, 563281
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2022, 29, 2, 153, 42, 18, 4, 14, 18, 8, 5, 8, 13,
        18, 43, 2, 17, 4, 5, 0.4646, 0.4419, 0.149, 9.3, 0.1, -2.4, 0),
    ('MIN', 2023, 25, 0, 75, 18, 12, 0, 12, 6, 5, 1, 4, 5,
        9, 18, 0, 6, 0, 0, 0.5000, 0.5000, 0.13, 8.6, 0.1, -2.8, 0),
    ('TOT', 2024, 36, 1, 499, 150, 95, 30, 65, 42, 20, 5, 27, 31,
        59, 126, 14, 41, 18, 22, 0.5528, 0.5238, 0.138, 11, 0.7, -2.7, -0.1),
    ('CHA', 2024, 16, 0, 280, 87, 51, 19, 32, 19, 10, 2, 18, 16,
        36, 76, 10, 27, 5, 8, 0.5470, 0.5395, 0.148, 10, 0.1, -4.7, -0.2),
    ('DET', 2024, 20, 1, 219, 63, 44, 11, 33, 23, 10, 3, 9, 15,
        23, 50, 4, 14, 13, 14, 0.5609, 0.5000, 0.126, 12.4, 0.5, 0, 0.1),
    ('DET', 2025, 6, 0, 60, 10, 6, 1, 5, 4, 2, 2, 1, 3,
        4, 7, 0, 1, 2, 2, 0.6345, 0.5714, 0.062, 8.9, 0.1, -1.3, 0);
