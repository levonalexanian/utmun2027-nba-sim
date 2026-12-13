-- https://www.nba.com/stats/player/1629111?PerMode=Totals
-- https://www.basketball-reference.com/players/l/landajo01.html
-- https://www.salaryswish.com/players/jock-landale
-- https://basketball.realgm.com/nba/draft/past_drafts/2018

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jock-landale', 1629111, 'Jock Landale', 'C', 'PF',
    83, 255, '1995-10-25', 'Australia', 'St. Mary''s', 'Melbourne United',
    2018, NULL, 5, '31', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2021, 54, 1, 589, 265, 138, 63, 75, 45, 10, 14, 31, 53,
        101, 204, 29, 89, 34, 41, 0.597, 0.566, 0.181, 16.0, 1.5, -0.4, 0.2),
    ('PHX', 2022, 69, 4, 978, 456, 280, 119, 161, 68, 16, 30, 59, 126,
        178, 337, 21, 84, 79, 105, 0.595, 0.559, 0.193, 16.4, 2.7, -1.1, 0.2),
    ('HOU', 2023, 56, 3, 763, 274, 172, 88, 84, 65, 20, 33, 31, 74,
        106, 206, 10, 40, 52, 65, 0.584, 0.539, 0.148, 15.6, 2.3, -0.1, 0.4),
    ('HOU', 2024, 42, 3, 500, 200, 137, 56, 81, 37, 13, 10, 21, 49,
        81, 152, 11, 26, 27, 40, 0.590, 0.569, 0.157, 16.0, 1.7, 0.4, 0.3),
    ('TOT', 2025, 68, 27, 1506, 718, 387, 183, 204, 115, 35, 36, 60, 150,
        282, 548, 74, 193, 80, 126, 0.595, 0.582, 0.183, 16.6, 3.8, -0.1, 0.7),
    ('MEM', 2025, 45, 25, 1060, 509, 292, 141, 151, 75, 25, 22, 46, 102,
        200, 389, 49, 129, 60, 89, 0.594, 0.577, 0.186, 16.8, 2.5, -0.2, 0.5),
    ('ATL', 2025, 23, 2, 446, 209, 95, 42, 53, 40, 10, 14, 14, 48,
        82, 159, 25, 64, 20, 37, 0.596, 0.594, 0.177, 16.0, 1.3, 0.1, 0.2);
