-- https://www.nba.com/stats/player/202691
-- https://www.basketball-reference.com/players/t/thompkl01.html
-- https://www.salaryswish.com/players/klay-thompson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'klay-thompson', 202691, 'Klay Thompson', 'SF', 'SG',
    77, 220, '1990-02-08', 'USA', 'Washington State', 'Washington State',
    2011, 11, 13, '31', 16666667
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 32, 32, 941, 652, 125, 15, 110, 88, 16, 17, 43, 54,
        246, 573, 114, 296, 46, 51, 0.547, 0.529, 0.296, 16.7, 1.8, 1.1, 0.7),
    ('GSW', 2022, 69, 69, 2279, 1509, 286, 39, 247, 163, 49, 29, 123, 130,
        546, 1252, 301, 731, 116, 132, 0.576, 0.556, 0.264, 14.7, 3.1, -0.3, 1),
    ('GSW', 2023, 77, 63, 2284, 1375, 254, 35, 219, 176, 50, 35, 117, 127,
        490, 1133, 268, 692, 127, 137, 0.576, 0.551, 0.242, 13.9, 3.6, -0.4, 0.9),
    ('DAL', 2024, 72, 72, 1965, 1005, 246, 44, 202, 145, 50, 30, 88, 81,
        361, 877, 216, 553, 67, 74, 0.552, 0.535, 0.218, 12.9, 1.8, -1, 0.5),
    ('DAL', 2025, 69, 8, 1497, 810, 143, 18, 125, 96, 33, 22, 63, 70,
        286, 728, 202, 527, 36, 47, 0.541, 0.532, 0.227, 11.4, 0.5, -1.4, 0.2);
