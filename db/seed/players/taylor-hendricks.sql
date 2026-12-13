-- https://www.nba.com/stats/player/1641707
-- https://www.basketball-reference.com/players/h/hendrta01.html
-- https://www.salaryswish.com/players/taylor-hendricks

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'taylor-hendricks', 1641707, 'Taylor Hendricks', 'PF', NULL,
    81, 215, '2003-11-22', 'USA', 'Central Florida', 'Central Florida',
    2023, 9, 3, '22', 6127080
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2023, 40, 23, 856, 292, 185, 46, 139, 32, 28, 30, 27, 77,
        108, 240, 53, 140, 23, 29, 0.578, 0.560, 0.137, 11.8, 1.2, -1.6, 0.1),
    ('UTA', 2024, 3, 3, 75, 14, 15, 5, 10, 2, 5, 4, 2, 8,
        4, 18, 3, 12, 3, 4, 0.354, 0.306, 0.121, 7.1, 0, -3.5, 0),
    ('TOT', 2025, 59, 17, 1118, 438, 221, 65, 156, 55, 50, 30, 50, 99,
        163, 355, 63, 184, 49, 72, 0.566, 0.548, 0.162, 12.2, 1.1, -2.4, -0.1),
    ('MEM', 2025, 26, 11, 626, 275, 122, 36, 86, 31, 37, 22, 30, 59,
        105, 227, 39, 114, 26, 40, 0.562, 0.548, 0.182, 13.7, 0.8, -1.5, 0.1),
    ('UTA', 2025, 33, 6, 492, 163, 99, 29, 70, 24, 13, 8, 20, 40,
        58, 128, 24, 70, 23, 32, 0.574, 0.547, 0.135, 10.2, 0.4, -3.5, -0.2);
