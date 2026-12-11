-- https://www.basketball-reference.com/players/m/mcbrimi01.html
-- https://www.nba.com/stats/player/1630540
-- https://www.salaryswish.com/players/miles-mcbride

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'miles-mcbride', 1630540, 'Miles McBride', 'SG', 'PG',
    74, 195, '2000-09-08', 'USA', 'West Virginia', 'West Virginia',
    2021, 36, 5, '2', 4333333
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 40, 2, 372, 89, 42, 4, 38, 41, 14, 1, 5, 45,
        32, 108, 17, 68, 8, 12, 0.393, 0.375, 0.139, 6.1, 0.2, -4.5, -0.2),
    ('NYK', 2022, 64, 2, 760, 222, 50, 13, 37, 72, 37, 8, 25, 60,
        77, 215, 40, 134, 28, 42, 0.475, 0.451, 0.146, 8.4, 0.7, -2.3, -0.1),
    ('NYK', 2023, 68, 14, 1328, 562, 100, 31, 69, 114, 50, 7, 30, 108,
        205, 454, 109, 266, 43, 50, 0.590, 0.572, 0.164, 13.1, 3.6, -0.1, 0.6),
    ('NYK', 2024, 64, 10, 1593, 611, 161, 47, 114, 187, 67, 17, 41, 108,
        222, 547, 115, 312, 52, 64, 0.531, 0.511, 0.168, 12.6, 3.2, 0.0, 0.8),
    ('NYK', 2025, 41, 15, 1080, 491, 100, 24, 76, 106, 35, 9, 33, 70,
        171, 404, 112, 271, 37, 47, 0.578, 0.562, 0.182, 13.1, 2.7, 1.2, 0.9);
