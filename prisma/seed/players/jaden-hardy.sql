-- https://www.nba.com/stats/player/1630702?PerMode=Totals
-- https://www.basketball-reference.com/players/h/hardyja02.html
-- https://www.salaryswish.com/players/jaden-hardy

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaden-hardy', 1630702, 'Jaden Hardy', 'SG', 'PG',
    75, 198, '2002-07-05', 'USA', 'NBA G League Ignite',
    2022, 37, 4, '8', 6000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2022, 48, 5, 708, 420, 89, 11, 78, 65, 17, 7, 46, 64,
        146, 333, 63, 156, 65, 79, 0.571, 0.533, 0.264, 14.6, 0.7, -2.3, 0.0),
    ('DAL', 2023, 73, 7, 989, 530, 131, 20, 111, 109, 22, 4, 62, 80,
        195, 479, 81, 224, 59, 76, 0.517, 0.492, 0.249, 11.2, 0.3, -4.1, -0.5),
    ('DAL', 2024, 57, 3, 907, 496, 89, 9, 80, 81, 28, 5, 82, 90,
        180, 414, 76, 197, 60, 86, 0.549, 0.527, 0.253, 10.4, -0.3, -4.7, -0.6),
    ('TOT', 2025, 57, 4, 898, 523, 86, 15, 71, 58, 16, 6, 62, 89,
        182, 429, 104, 262, 55, 75, 0.566, 0.545, 0.244, 10.9, -0.2, -4.8, -0.6),
    ('DAL', 2025, 34, 4, 428, 233, 47, 11, 36, 29, 9, 2, 27, 39,
        78, 194, 46, 124, 31, 40, 0.551, 0.521, 0.233, 10.6, 0.1, -3.8, -0.2),
    ('WAS', 2025, 23, 0, 470, 290, 39, 4, 35, 29, 7, 4, 35, 50,
        104, 235, 58, 138, 24, 35, 0.579, 0.566, 0.254, 11.1, -0.3, -5.7, -0.4);
