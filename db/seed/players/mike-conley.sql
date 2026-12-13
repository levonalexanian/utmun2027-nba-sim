-- https://www.nba.com/stats/player/201144
-- https://www.basketball-reference.com/players/c/conlemi01.html
-- https://www.salaryswish.com/players/mike-conley
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/mike-conley/329468/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mike-conley', 201144, 'Mike Conley', 'PG', NULL,
    73, 175, '1987-10-11', 'USA', 'Ohio State', 'Ohio State',
    2007, 4, 19, '10', 11064961
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 72, 72, 2058, 986, 217, 47, 170, 385, 96, 21, 123, 142,
        344, 791, 169, 414, 129, 162, 0.572, 0.542, 0.209, 17.2, 6.7, 3.1, 2.7),
    ('TOT', 2022, 67, 66, 2029, 798, 182, 33, 149, 450, 73, 14, 103, 139,
        261, 610, 135, 351, 141, 169, 0.583, 0.539, 0.163, 14.7, 5.5, 0.9, 1.5),
    ('UTA', 2022, 43, 42, 1276, 461, 107, 17, 90, 330, 44, 10, 74, 94,
        153, 375, 77, 213, 78, 96, 0.552, 0.511, 0.161, 13.9, 3, 0.2, 0.7),
    ('MIN', 2022, 24, 24, 753, 337, 75, 16, 59, 120, 29, 4, 29, 45,
        108, 235, 58, 138, 63, 73, 0.631, 0.583, 0.168, 16.1, 2.5, 2, 0.7),
    ('MIN', 2023, 76, 76, 2193, 869, 218, 37, 181, 449, 88, 17, 102, 128,
        294, 644, 179, 405, 102, 112, 0.627, 0.595, 0.160, 15.8, 8.2, 3.4, 3),
    ('MIN', 2024, 71, 64, 1756, 582, 182, 32, 150, 319, 79, 14, 75, 111,
        187, 468, 127, 310, 81, 90, 0.573, 0.535, 0.144, 13.3, 5.2, 1.2, 1.4),
    ('MIN', 2025, 54, 15, 991, 245, 93, 18, 75, 157, 35, 14, 34, 84,
        72, 215, 56, 166, 45, 50, 0.517, 0.465, 0.115, 9.4, 1.9, -1.3, 0.2);
