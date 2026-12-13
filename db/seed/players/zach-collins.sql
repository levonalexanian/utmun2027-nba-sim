-- https://www.nba.com/stats/player/1628380
-- https://www.basketball-reference.com/players/c/colliza01.html
-- https://www.salaryswish.com/players/zach-collins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zach-collins', 1628380, 'Zach Collins', 'C', 'PF',
    81, 240, '1997-11-19', 'USA', 'Gonzaga', 'Gonzaga',
    2017, 10, 8, '12', 18080496
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 28, 4, 502, 218, 153, 46, 107, 61, 13, 23, 45, 67,
        76, 155, 14, 41, 52, 65, 0.594, 0.535, 0.192, 16.4, 1.2, -0.2, 0.2),
    ('SAS', 2022, 63, 26, 1441, 731, 402, 116, 286, 180, 37, 49, 129, 199,
        284, 548, 55, 147, 108, 142, 0.599, 0.568, 0.212, 16.4, 2.2, -0.2, 0.6),
    ('SAS', 2023, 69, 29, 1526, 776, 370, 118, 252, 194, 34, 52, 132, 206,
        298, 616, 58, 181, 122, 162, 0.565, 0.531, 0.227, 14.3, 1.8, -2, 0),
    ('TOT', 2024, 64, 12, 977, 407, 288, 102, 186, 111, 29, 29, 60, 132,
        153, 302, 32, 106, 69, 78, 0.605, 0.560, 0.171, 16, 2.7, 0, 0.5),
    ('SAS', 2024, 36, 4, 425, 167, 101, 38, 63, 52, 14, 15, 23, 70,
        61, 132, 14, 46, 31, 35, 0.566, 0.515, 0.171, 14.4, 1, -0.1, 0.2),
    ('CHI', 2024, 28, 8, 552, 240, 187, 64, 123, 59, 15, 14, 37, 62,
        92, 170, 18, 60, 38, 43, 0.635, 0.594, 0.171, 17.2, 1.7, 0.1, 0.3),
    ('CHI', 2025, 10, 0, 184, 97, 56, 16, 40, 15, 2, 4, 10, 18,
        37, 64, 9, 21, 14, 20, 0.666, 0.648, 0.188, 17.9, 0.5, 0.2, 0.1);
