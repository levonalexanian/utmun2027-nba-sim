-- https://www.nba.com/stats/player/1629162
-- https://www.basketball-reference.com/players/m/mclaujo01.html
-- https://www.salaryswish.com/players/jordan-mclaughlin
-- https://basketball.realgm.com/player/Jordan-McLaughlin/Summary/52558

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-mclaughlin', 1629162, 'Jordan McLaughlin', 'PG', NULL,
    71, 185, '1996-04-09', 'USA', 'Southern California', 'Long Island Nets',
    2018, NULL, 7, '0', 2874436
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 62, 3, 902, 233, 94, 22, 72, 180, 57, 10, 38, 54,
        88, 200, 27, 85, 30, 40, 0.535, 0.508, 0.118, 13.4, 2.3, 0.4, 0.6),
    ('MIN', 2022, 43, 0, 678, 161, 62, 15, 47, 148, 32, 4, 33, 28,
        61, 145, 24, 78, 15, 18, 0.526, 0.503, 0.117, 11.8, 1.3, -0.7, 0.2),
    ('MIN', 2023, 56, 0, 626, 195, 72, 18, 54, 110, 35, 7, 19, 31,
        70, 145, 42, 89, 13, 18, 0.638, 0.628, 0.121, 15.5, 2.5, 4.2, 1),
    ('TOT', 2024, 46, 0, 314, 98, 30, 6, 24, 51, 16, 1, 16, 18,
        31, 72, 19, 46, 17, 22, 0.600, 0.563, 0.133, 12.3, 0.6, -1.6, 0),
    ('SAC', 2024, 28, 0, 190, 53, 21, 4, 17, 24, 11, 0, 11, 13,
        16, 44, 10, 26, 11, 16, 0.519, 0.477, 0.140, 9.4, 0.2, -3.5, -0.1),
    ('SAS', 2024, 18, 0, 124, 45, 9, 2, 7, 27, 5, 1, 5, 5,
        15, 28, 9, 20, 6, 6, 0.734, 0.696, 0.123, 16.9, 0.5, 1.3, 0.1),
    ('SAS', 2025, 44, 0, 282, 89, 32, 7, 25, 38, 20, 2, 15, 11,
        33, 79, 17, 40, 6, 7, 0.542, 0.525, 0.145, 12, 0.6, 0.6, 0.2);
