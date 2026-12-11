-- https://www.nba.com/stats/player/203952?PerMode=Totals
-- https://www.basketball-reference.com/players/w/wiggian01.html
-- https://www.salaryswish.com/players/andrew-wiggins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'andrew-wiggins', 203952, 'Andrew Wiggins', 'SF', 'SG',
    78, 197, '1995-02-23', 'Canada', 'Kansas', 'Kansas',
    2014, 1, 12, '22', 28223215
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 73, 73, 2330, 1256, 325, 85, 240, 161, 76, 51, 111, 158,
        475, 1019, 157, 399, 149, 235, 0.560, 0.543, 0.231, 15.0, 5.1, 0.4, 1.4),
    ('GSW', 2022, 37, 37, 1190, 633, 186, 61, 125, 85, 45, 28, 48, 107,
        250, 529, 89, 225, 44, 72, 0.564, 0.557, 0.215, 14.7, 2.3, -0.5, 0.5),
    ('GSW', 2023, 71, 59, 1920, 939, 321, 108, 213, 119, 42, 41, 87, 147,
        353, 780, 91, 254, 142, 189, 0.544, 0.511, 0.209, 12.7, 2.8, -2.5, -0.3),
    ('TOT', 2024, 60, 60, 1842, 1078, 269, 89, 180, 158, 60, 50, 99, 101,
        376, 839, 130, 348, 196, 257, 0.566, 0.526, 0.245, 16.4, 4.0, 0.9, 1.4),
    ('GSW', 2024, 43, 43, 1296, 755, 197, 66, 131, 102, 40, 33, 56, 70,
        261, 588, 94, 248, 139, 179, 0.566, 0.524, 0.235, 16.4, 3.2, 1.0, 1.0),
    ('MIA', 2024, 17, 17, 546, 323, 72, 23, 49, 56, 20, 17, 43, 31,
        115, 251, 36, 100, 57, 78, 0.566, 0.530, 0.267, 16.4, 0.8, 0.7, 0.4),
    ('MIA', 2025, 68, 68, 2063, 1045, 329, 115, 214, 182, 76, 69, 103, 156,
        390, 821, 138, 333, 127, 162, 0.586, 0.559, 0.197, 15.1, 4.6, 1.2, 1.7);
