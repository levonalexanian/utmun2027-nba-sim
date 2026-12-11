-- https://www.nba.com/stats/player/1630164
-- https://www.basketball-reference.com/players/w/wisemja01.html
-- https://www.salaryswish.com/players/james-wiseman
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'james-wiseman', 1630164, 'James Wiseman', 'C', NULL,
    84, 240, '2001-03-31', 'USA', 'Memphis', NULL,
    2020, 2, 6, 1153330
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 45, 22, 867, 450, 267, 73, 194, 30, 7, 27, 51, 108,
        189, 339, 4, 20, 68, 97, 0.5895, 0.5634, 0.212, 15.6, 1.4, -3.5, -0.3),
    ('DET', 2022, 24, 22, 605, 305, 194, 55, 139, 16, 4, 20, 37, 69,
        130, 245, 3, 18, 42, 59, 0.5628, 0.5367, 0.217, 15, 0.6, -4.3, -0.4),
    ('GSW', 2022, 21, 0, 262, 145, 73, 18, 55, 14, 3, 7, 14, 39,
        59, 94, 1, 2, 26, 38, 0.6548, 0.6330, 0.2, 17.1, 0.8, -1.7, 0),
    ('DET', 2023, 63, 6, 1091, 446, 336, 110, 226, 54, 12, 39, 66, 141,
        187, 305, 0, 2, 72, 102, 0.6374, 0.6131, 0.163, 14.8, 2.1, -3.5, -0.4),
    ('IND', 2024, 1, 0, 5, 6, 1, 0, 1, 0, 0, 0, 0, 0,
        2, 4, 0, 1, 2, 2, 0.6148, 0.5000, 0.422, 31.2, 0, 1.6, 0),
    ('IND', 2025, 4, 1, 58, 13, 8, 5, 3, 3, 0, 1, 5, 10,
        6, 10, 0, 0, 1, 2, 0.5974, 0.6000, 0.116, 4.1, 0, -9, -0.1);
