-- https://www.nba.com/stats/player/203078
-- https://www.basketball-reference.com/players/b/bealbr01.html
-- https://www.salaryswish.com/players/bradley-beal
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/bradley-beal/606912/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bradley-beal', 203078, 'Bradley Beal', 'SG', NULL,
    76, 207, '1993-06-28', 'USA', 'Florida', 'Florida',
    2012, 3, 14, '0', 24737010
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 40, 40, 1439, 928, 189, 38, 151, 265, 36, 15, 135, 95,
        348, 771, 63, 210, 169, 203, 0.539, 0.492, 0.308, 17.5, 1.4, 0.8, 1),
    ('WAS', 2022, 50, 50, 1673, 1160, 196, 41, 155, 271, 45, 33, 145, 107,
        444, 878, 80, 219, 192, 228, 0.593, 0.551, 0.292, 19.7, 3.4, 1.8, 1.6),
    ('PHX', 2023, 53, 53, 1767, 964, 232, 54, 178, 265, 52, 27, 131, 127,
        377, 735, 101, 235, 109, 134, 0.607, 0.582, 0.227, 16.3, 3.9, 0.4, 1.1),
    ('PHX', 2024, 53, 38, 1702, 902, 177, 34, 143, 195, 58, 28, 99, 136,
        345, 694, 102, 264, 110, 137, 0.598, 0.571, 0.221, 15.2, 2.4, -1.1, 0.4),
    ('LAC', 2025, 6, 6, 121, 49, 5, 2, 3, 10, 3, 0, 9, 14,
        18, 48, 7, 19, 6, 8, 0.476, 0.448, 0.222, 5.1, -0.2, -10.6, -0.3);
