-- https://www.nba.com/stats/player/1630170
-- https://www.basketball-reference.com/players/v/vassede01.html
-- https://www.salaryswish.com/players/devin-vassell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'devin-vassell', 1630170, 'Devin Vassell', 'SG', 'SF',
    77, 200, '2000-08-23', 'USA', 'Florida State', 'Florida State',
    2020, 11, 6, '24', 27000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 71, 32, 1937, 872, 306, 44, 262, 136, 76, 41, 58, 143,
        326, 764, 137, 380, 83, 99, 0.540, 0.516, 0.189, 13.3, 3.3, -0.5, 0.7),
    ('SAS', 2022, 38, 32, 1178, 703, 148, 8, 140, 136, 43, 17, 57, 57,
        261, 595, 103, 266, 78, 100, 0.550, 0.525, 0.244, 15.5, 1.2, 0.4, 0.7),
    ('SAS', 2023, 68, 62, 2248, 1323, 261, 27, 234, 277, 73, 23, 108, 74,
        498, 1056, 166, 446, 161, 201, 0.578, 0.550, 0.235, 15.7, 3.6, 0, 1.1),
    ('SAS', 2024, 64, 53, 1983, 1041, 255, 34, 221, 183, 84, 33, 88, 108,
        394, 889, 158, 429, 95, 120, 0.553, 0.532, 0.221, 14.2, 2.2, -1.1, 0.4),
    ('SAS', 2025, 67, 65, 2044, 932, 269, 39, 230, 167, 57, 25, 60, 106,
        330, 755, 166, 432, 106, 130, 0.574, 0.547, 0.180, 13, 4.9, 0.5, 1.3);
