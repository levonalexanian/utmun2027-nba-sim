-- https://www.nba.com/stats/player/202684
-- https://www.basketball-reference.com/players/t/thomptr01.html
-- https://www.salaryswish.com/players/tristan-thompson
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'tristan-thompson', 202684, 'Tristan Thompson', 'C', NULL,
    81, 254, '1991-03-13', 'Canada', 'Texas', NULL,
    2011, 4, 14, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 57, 6, 897, 344, 288, 120, 168, 34, 23, 21, 45, 98,
        141, 267, 1, 3, 61, 116, 0.5408, 0.5300, 0.175, 14.9, 1.6, -3.1, -0.3),
    ('CHI', 2021, 23, 3, 376, 130, 109, 41, 68, 14, 12, 7, 12, 39,
        52, 92, 0, 2, 26, 48, 0.5746, 0.5652, 0.147, 15, 1, -1.7, 0),
    ('IND', 2021, 4, 0, 66, 29, 18, 7, 11, 2, 0, 2, 4, 7,
        13, 24, 0, 0, 3, 8, 0.5269, 0.5417, 0.204, 12.5, 0, -6.8, -0.1),
    ('SAC', 2021, 30, 3, 455, 185, 161, 72, 89, 18, 11, 12, 29, 52,
        76, 151, 1, 1, 32, 60, 0.5214, 0.5066, 0.195, 15.1, 0.6, -3.7, -0.2),
    ('CLE', 2023, 49, 0, 549, 161, 174, 73, 101, 51, 12, 14, 29, 59,
        73, 120, 0, 1, 15, 52, 0.5634, 0.6083, 0.138, 13.9, 1.4, -1.4, 0.1),
    ('CLE', 2024, 40, 0, 328, 69, 134, 32, 102, 24, 2, 11, 14, 36,
        31, 71, 0, 3, 7, 30, 0.4097, 0.4366, 0.127, 9.1, 0.4, -4.6, -0.2);
