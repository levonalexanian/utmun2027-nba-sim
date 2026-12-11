-- https://www.nba.com/stats/player/1628396?PerMode=Totals
-- https://www.basketball-reference.com/players/b/bradlto01.html
-- https://www.salaryswish.com/players/tony-bradley
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/tony-bradley/950065/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tony-bradley', 1628396, 'Tony Bradley', 'C', NULL,
    82, 248, '1998-01-08', 'USA', 'North Carolina', 'North Carolina',
    2017, 28, 8, '13', 1813298
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 55, 7, 549, 163, 186, 67, 119, 27, 10, 33, 34, 62,
        72, 123, 0, 0, 19, 29, 0.600, 0.585, 0.136, 14.9, 1.3, -1.8, 0.0),
    ('CHI', 2022, 12, 0, 33, 19, 11, 1, 10, 1, 1, 1, 1, 2,
        6, 12, 3, 5, 4, 4, 0.690, 0.625, 0.198, 21.7, 0.2, 4.9, 0.1),
    ('IND', 2024, 14, 0, 113, 61, 42, 18, 24, 6, 2, 9, 5, 11,
        29, 45, 1, 3, 2, 6, 0.640, 0.656, 0.201, 23.2, 0.4, 1.2, 0.1),
    ('TOT', 2025, 41, 4, 451, 162, 116, 60, 56, 22, 6, 7, 18, 62,
        64, 117, 2, 4, 32, 43, 0.596, 0.556, 0.145, 12.8, 0.9, -4.2, -0.3),
    ('IND', 2025, 38, 3, 416, 151, 107, 56, 51, 20, 6, 7, 17, 60,
        59, 106, 1, 2, 32, 43, 0.604, 0.561, 0.145, 13.0, 0.9, -4.1, -0.2),
    ('ATL', 2025, 3, 1, 34, 11, 9, 4, 5, 2, 0, 0, 1, 2,
        5, 11, 1, 2, 0, 0, 0.500, 0.500, 0.147, 10.2, 0.0, -6.2, 0.0);
