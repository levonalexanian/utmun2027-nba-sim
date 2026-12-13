-- https://www.nba.com/stats/player/1628991
-- https://www.basketball-reference.com/players/j/jacksja02.html
-- https://www.salaryswish.com/players/jaren-jacksonjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaren-jackson-jr', 1628991, 'Jaren Jackson Jr.', 'C', 'PF',
    82, 242, '1999-09-15', 'USA', 'Michigan State', 'Michigan State',
    2018, 4, 8, '20', 35000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 78, 78, 2126, 1272, 454, 119, 335, 86, 73, 177, 130, 272,
        430, 1036, 128, 401, 284, 345, 0.535, 0.477, 0.254, 17.0, 5.4, -0.1, 1.0),
    ('MEM', 2022, 63, 63, 1788, 1173, 426, 108, 318, 60, 65, 189, 107, 227,
        416, 822, 100, 282, 241, 306, 0.613, 0.567, 0.247, 21.6, 6.6, 2.8, 2.2),
    ('MEM', 2023, 66, 66, 2124, 1486, 365, 85, 280, 154, 80, 106, 160, 235,
        516, 1162, 117, 366, 337, 417, 0.552, 0.494, 0.304, 17.4, 3.0, 0.4, 1.3),
    ('MEM', 2024, 74, 74, 2207, 1641, 417, 91, 326, 148, 92, 113, 153, 257,
        592, 1213, 146, 389, 311, 398, 0.591, 0.548, 0.281, 19.6, 6.4, 2.3, 2.4),
    ('TOT', 2025, 48, 48, 1455, 931, 272, 42, 230, 94, 53, 69, 107, 179,
        342, 719, 84, 235, 163, 203, 0.576, 0.534, 0.262, 15.7, 1.4, -0.6, 0.5),
    ('MEM', 2025, 45, 45, 1382, 864, 259, 41, 218, 86, 47, 68, 100, 170,
        318, 670, 79, 220, 149, 187, 0.574, 0.534, 0.256, 15.4, 1.3, -0.8, 0.4),
    ('UTA', 2025, 3, 3, 72, 67, 13, 1, 12, 8, 6, 1, 7, 9,
        24, 49, 5, 15, 14, 16, 0.598, 0.541, 0.360, 23.2, 0.1, 4.6, 0.1);
