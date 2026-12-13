-- https://www.nba.com/stats/player/1630551?PerMode=Totals
-- https://www.basketball-reference.com/players/c/champju01.html
-- https://www.salaryswish.com/players/justin-champagnie
-- https://basketball.realgm.com/nba/draft/past_drafts/2021

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'justin-champagnie', 1630551, 'Justin Champagnie', 'SF', 'PF',
    78, 206, '2001-06-29', 'USA', 'Pittsburgh', 'Pittsburgh',
    2021, NULL, 5, '9', 2349578
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 36, 0, 281, 81, 72, 37, 35, 11, 8, 4, 8, 32,
        31, 67, 10, 28, 9, 9, 0.571, 0.537, 0.120, 13.6, 0.8, -2.0, 0.0),
    ('TOT', 2022, 5, 0, 34, 11, 8, 3, 5, 4, 1, 0, 0, 2,
        5, 15, 1, 5, 0, 0, 0.367, 0.367, 0.192, 10.3, 0.0, -7.9, -0.1),
    ('TOR', 2022, 3, 0, 11, 6, 4, 1, 3, 1, 0, 0, 0, 1,
        3, 3, 0, 0, 0, 0, 1.000, 1.000, 0.116, 28.9, 0.1, 8.1, 0.0),
    ('BOS', 2022, 2, 0, 23, 5, 4, 2, 2, 3, 1, 0, 0, 1,
        2, 12, 1, 5, 0, 0, 0.208, 0.208, 0.228, 1.5, -0.1, -15.5, -0.1),
    ('WAS', 2023, 15, 1, 235, 89, 53, 19, 34, 19, 10, 9, 10, 14,
        32, 78, 13, 45, 12, 15, 0.526, 0.494, 0.170, 13.6, 0.3, -1.8, 0.0),
    ('WAS', 2024, 62, 31, 1341, 544, 351, 112, 239, 60, 65, 39, 54, 110,
        210, 411, 74, 193, 50, 73, 0.614, 0.601, 0.156, 15.7, 2.8, -0.5, 0.5),
    ('WAS', 2025, 69, 19, 1377, 597, 384, 145, 239, 84, 59, 43, 45, 114,
        232, 462, 53, 166, 80, 102, 0.589, 0.560, 0.167, 17.3, 3.1, -0.4, 0.6);
