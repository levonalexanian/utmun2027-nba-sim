-- https://www.nba.com/stats/player/1626166
-- https://www.basketball-reference.com/players/p/payneca01.html
-- https://www.salaryswish.com/players/cam-payne
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'cameron-payne', 1626166, 'Cameron Payne', 'PG', NULL,
    74, 183, '1994-08-08', 'USA', 'Murray State', NULL,
    2015, 14, 11, 1127841
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 58, 12, 1278, 626, 175, 24, 151, 282, 40, 17, 103, 119,
        240, 587, 71, 211, 75, 89, 0.4999, 0.4693, 0.246, 13.8, 1.9, 0, 0.7),
    ('PHX', 2022, 48, 15, 968, 493, 106, 12, 94, 214, 33, 8, 81, 88,
        188, 453, 68, 185, 49, 64, 0.5123, 0.4901, 0.248, 13.2, 1.1, -1.2, 0.2),
    ('TOT', 2023, 78, 10, 1304, 578, 117, 21, 96, 205, 42, 11, 66, 126,
        208, 481, 104, 267, 58, 67, 0.5661, 0.5405, 0.191, 12.8, 2.4, -1.1, 0.3),
    ('MIL', 2023, 47, 2, 702, 291, 62, 5, 57, 109, 22, 3, 31, 73,
        101, 222, 52, 131, 37, 44, 0.6028, 0.5721, 0.167, 12.6, 1.6, -1.5, 0.1),
    ('PHI', 2023, 31, 8, 602, 287, 55, 16, 39, 96, 20, 8, 35, 53,
        107, 259, 52, 136, 21, 23, 0.5332, 0.5135, 0.218, 13, 0.8, -0.7, 0.2),
    ('NYK', 2024, 72, 5, 1090, 500, 104, 14, 90, 203, 39, 16, 52, 111,
        179, 446, 93, 256, 49, 54, 0.5322, 0.5056, 0.208, 13.8, 2.3, -0.2, 0.5),
    ('PHI', 2025, 22, 1, 374, 163, 44, 3, 41, 58, 24, 7, 11, 30,
        56, 149, 32, 97, 19, 22, 0.5136, 0.4832, 0.192, 14.4, 0.8, 0.3, 0.2);
