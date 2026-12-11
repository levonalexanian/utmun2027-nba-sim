-- https://www.nba.com/stats/player/1630598
-- https://www.basketball-reference.com/players/w/wiggiaa01.html
-- https://www.salaryswish.com/players/aaron-wiggins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aaron-wiggins', 1630598, 'Aaron Wiggins', 'SG', NULL,
    77, 190, '1999-01-02', 'USA', 'Maryland', 'Maryland',
    2021, 55, 5, '21', 9672897
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 50, 35, 1209, 416, 178, 51, 127, 68, 30, 10, 54, 93,
        156, 337, 42, 138, 62, 85, 0.556, 0.525, 0.153, 10.3, 1.2, -4.3, -0.7),
    ('OKC', 2022, 70, 14, 1297, 479, 210, 68, 142, 80, 39, 15, 55, 110,
        186, 363, 48, 122, 59, 71, 0.607, 0.579, 0.145, 12.2, 2.6, -2.1, 0.0),
    ('OKC', 2023, 78, 4, 1228, 542, 186, 60, 126, 86, 56, 19, 56, 91,
        212, 377, 62, 126, 56, 71, 0.664, 0.645, 0.164, 15.6, 3.7, 0.7, 0.8),
    ('OKC', 2024, 76, 26, 1744, 914, 295, 81, 214, 134, 60, 18, 69, 101,
        355, 728, 130, 339, 74, 89, 0.596, 0.577, 0.203, 16.1, 5.4, 1.1, 1.4),
    ('OKC', 2025, 65, 21, 1414, 611, 199, 41, 158, 109, 60, 28, 81, 83,
        231, 536, 96, 270, 53, 72, 0.538, 0.521, 0.199, 11.7, 2.1, -0.9, 0.4);
