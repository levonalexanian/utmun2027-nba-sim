-- https://www.basketball-reference.com/players/t/terryda01.html
-- https://www.nba.com/stats/player/1631207
-- https://www.salaryswish.com/players/dalen-terry

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dalen-terry', 1631207, 'Dalen Terry', 'SG', 'PG',
    78, 210, '2002-07-12', 'USA', 'Arizona', 'Arizona',
    2022, 18, 4, '14', 5525049
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2022, 38, 0, 214, 85, 37, 12, 25, 22, 11, 5, 8, 24,
        32, 72, 7, 27, 14, 21, 0.523, 0.493, 0.184, 14.1, 0.5, 0.0, 0.1),
    ('CHI', 2023, 59, 2, 681, 180, 113, 29, 84, 81, 27, 18, 32, 81,
        69, 157, 17, 74, 25, 43, 0.512, 0.494, 0.134, 10.2, 0.8, -2.3, 0.0),
    ('CHI', 2024, 73, 5, 987, 326, 124, 38, 86, 97, 44, 15, 53, 114,
        120, 268, 37, 104, 49, 69, 0.546, 0.517, 0.149, 9.6, 1.1, -3.8, -0.5),
    ('TOT', 2025, 48, 0, 551, 176, 86, 26, 60, 66, 29, 15, 26, 49,
        68, 155, 24, 66, 16, 30, 0.523, 0.516, 0.148, 11.6, 0.7, -1.7, 0.0),
    ('CHI', 2025, 34, 0, 377, 118, 64, 19, 45, 43, 22, 11, 21, 33,
        45, 102, 19, 46, 9, 17, 0.539, 0.534, 0.144, 11.6, 0.5, -1.3, 0.1),
    ('PHI', 2025, 14, 0, 174, 58, 22, 7, 15, 23, 7, 4, 5, 16,
        23, 53, 5, 20, 7, 13, 0.494, 0.481, 0.155, 11.7, 0.3, -2.4, 0.0);
