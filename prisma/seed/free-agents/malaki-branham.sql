-- https://www.nba.com/stats/player/1631103
-- https://www.basketball-reference.com/players/b/branhma01.html
-- https://www.salaryswish.com/players/malaki-branham
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'malaki-branham', 1631103, 'Malaki Branham', 'SG', 'PG',
    76, 180, '2003-05-12', 'USA', 'Ohio State', NULL,
    2022, 20, 4, 4962033
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2022, 66, 32, 1550, 673, 181, 28, 153, 127, 33, 7, 76, 115,
        269, 611, 77, 255, 58, 70, 0.5243, 0.5033, 0.191, 9.5, -0.1, -5.2, -1.3),
    ('SAS', 2023, 75, 29, 1594, 690, 148, 28, 120, 156, 27, 8, 91, 94,
        271, 628, 93, 268, 55, 63, 0.5261, 0.5056, 0.198, 8.7, -0.3, -5.6, -1.5),
    ('SAS', 2024, 47, 0, 427, 235, 51, 7, 44, 38, 11, 2, 34, 29,
        87, 190, 34, 84, 27, 33, 0.5745, 0.5474, 0.238, 12, 0.1, -3.2, -0.1),
    ('WAS', 2025, 28, 0, 275, 128, 44, 12, 32, 23, 10, 3, 15, 21,
        43, 91, 14, 37, 28, 34, 0.6040, 0.5495, 0.184, 14, 0.4, -2.2, 0);
