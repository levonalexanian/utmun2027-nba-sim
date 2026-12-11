-- https://www.nba.com/stats/player/1629006
-- https://www.basketball-reference.com/players/o/okogijo01.html
-- https://www.salaryswish.com/players/josh-okogie
-- https://www.nba.com/stats/players/traditional?Season=2024-25&SeasonType=Regular%20Season&PerMode=Totals&TeamID=1610612756

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'josh-okogie', 1629006, 'Josh Okogie', 'SG', NULL,
    76, 213, '1998-09-01', 'Nigeria', 'Georgia Tech', 'Georgia Tech',
    2018, 20, 8, '20', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 49, 6, 516, 133, 70, 29, 41, 25, 26, 12, 23, 53,
        42, 104, 14, 47, 35, 51, 0.526, 0.471, 0.121, 9, 0.7, -2.7, -0.1),
    ('PHX', 2022, 72, 26, 1351, 529, 251, 109, 142, 105, 56, 34, 63, 114,
        162, 414, 66, 197, 139, 192, 0.531, 0.471, 0.177, 13.3, 2.8, -0.2, 0.6),
    ('PHX', 2023, 60, 11, 960, 277, 154, 74, 80, 64, 48, 24, 36, 68,
        86, 206, 29, 94, 76, 102, 0.552, 0.488, 0.130, 12, 2.1, -0.5, 0.4),
    ('TOT', 2024, 40, 7, 625, 283, 113, 45, 68, 33, 48, 19, 31, 47,
        94, 212, 32, 92, 63, 85, 0.567, 0.519, 0.195, 16.3, 1.3, 1.5, 0.6),
    ('CHA', 2024, 15, 6, 274, 133, 41, 13, 28, 19, 27, 8, 15, 19,
        38, 98, 16, 50, 41, 53, 0.548, 0.469, 0.212, 16.8, 0.6, 3.1, 0.4),
    ('PHX', 2024, 25, 1, 351, 150, 72, 32, 40, 14, 21, 11, 16, 28,
        56, 114, 16, 42, 22, 32, 0.586, 0.561, 0.181, 15.8, 0.7, 0.4, 0.2),
    ('HOU', 2025, 78, 32, 1354, 353, 200, 81, 119, 69, 63, 16, 41, 107,
        125, 294, 62, 161, 41, 69, 0.544, 0.531, 0.113, 9.9, 2.7, -1.2, 0.3);
