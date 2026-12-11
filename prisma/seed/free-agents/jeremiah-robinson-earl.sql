-- https://www.nba.com/stats/player/1630526
-- https://www.basketball-reference.com/players/r/robinje02.html
-- https://www.salaryswish.com/players/jeremiah-robinson-earl
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'jeremiah-robinson-earl', 1630526, 'Jeremiah Robinson-Earl', 'PF', 'C',
    81, 240, '2000-11-03', 'USA', 'Villanova', NULL,
    2021, 32, 5, 749754
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 49, 36, 1087, 366, 274, 75, 199, 49, 29, 15, 39, 75,
        134, 324, 58, 165, 40, 54, 0.5262, 0.5031, 0.154, 11.7, 1.5, -2.2, -0.1),
    ('OKC', 2022, 43, 20, 814, 292, 180, 71, 109, 43, 24, 11, 19, 71,
        110, 248, 37, 111, 35, 42, 0.5479, 0.5181, 0.146, 13, 1.9, -1.5, 0.1),
    ('NOP', 2023, 39, 1, 334, 115, 76, 23, 53, 21, 10, 4, 16, 24,
        45, 95, 13, 39, 12, 16, 0.5635, 0.5421, 0.154, 11.8, 0.6, -2.2, 0),
    ('NOP', 2024, 66, 9, 1239, 418, 315, 110, 205, 88, 39, 7, 51, 79,
        158, 347, 56, 164, 46, 55, 0.5630, 0.5360, 0.144, 12.9, 1.7, -2.5, -0.2),
    ('TOT', 2025, 22, 3, 361, 101, 103, 36, 67, 15, 9, 1, 12, 26,
        37, 100, 10, 41, 17, 18, 0.4679, 0.4200, 0.141, 9.3, 0.2, -5.2, -0.3),
    ('DAL', 2025, 5, 0, 61, 22, 15, 4, 11, 3, 2, 0, 2, 3,
        8, 17, 2, 8, 4, 4, 0.5864, 0.5294, 0.142, 12.9, 0.1, -4.1, 0),
    ('IND', 2025, 17, 3, 300, 79, 88, 32, 56, 12, 7, 1, 10, 23,
        29, 83, 8, 33, 13, 14, 0.4430, 0.3976, 0.14, 8.6, 0.1, -5.4, -0.3);
