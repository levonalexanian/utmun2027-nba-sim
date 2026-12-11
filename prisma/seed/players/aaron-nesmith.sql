-- https://www.nba.com/stats/player/1630174
-- https://www.basketball-reference.com/players/n/nesmiaa01.html
-- https://www.salaryswish.com/players/aaron-nesmith

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aaron-nesmith', 1630174, 'Aaron Nesmith', 'SF', NULL,
    77, 215, '1999-10-16', 'USA', 'Vanderbilt', 'Vanderbilt',
    2020, 14, 6, '23', 11000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 52, 3, 574, 196, 89, 15, 74, 22, 20, 5, 31, 70,
        72, 182, 31, 115, 21, 26, 0.507, 0.481, 0.172, 7.3, 0.4, -4.3, -0.3),
    ('IND', 2022, 73, 60, 1816, 738, 277, 62, 215, 98, 55, 34, 75, 235,
        252, 590, 115, 314, 119, 142, 0.566, 0.525, 0.168, 10.5, 2, -3, -0.4),
    ('IND', 2023, 72, 47, 1995, 877, 275, 63, 212, 108, 65, 49, 64, 241,
        315, 635, 140, 334, 107, 137, 0.631, 0.606, 0.160, 12.8, 4.1, -0.5, 0.8),
    ('IND', 2024, 45, 37, 1123, 541, 178, 37, 141, 54, 35, 17, 37, 114,
        192, 379, 84, 195, 73, 80, 0.653, 0.617, 0.174, 14.6, 2.9, -0.5, 0.4),
    ('IND', 2025, 45, 42, 1335, 621, 187, 48, 139, 86, 26, 23, 63, 124,
        212, 512, 105, 277, 92, 111, 0.554, 0.517, 0.198, 10.8, 0.7, -3.4, -0.5);
