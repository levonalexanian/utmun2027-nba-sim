-- https://www.nba.com/stats/player/1631123
-- https://www.basketball-reference.com/players/b/bouyeja01.html
-- https://www.salaryswish.com/players/jamaree-bouyea
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/jamaree-bouyea/1068236/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamaree-bouyea', 1631123, 'Jamaree Bouyea', 'PG', 'SG',
    74, 180, '1999-06-27', 'USA', 'San Francisco', 'Sioux Falls Skyforce',
    2022, NULL, 4, '17', 1032108
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 5, 0, 71, 15, 6, 1, 5, 4, 4, 2, 4, 6,
        6, 14, 2, 6, 1, 2, 0.504, 0.500, 0.118, 6.5, 0, -4.2, 0),
    ('MIA', 2022, 4, 0, 65, 15, 5, 1, 4, 4, 4, 2, 4, 5,
        6, 13, 2, 5, 1, 2, 0.540, 0.538, 0.122, 7.8, 0, -2.9, 0),
    ('WAS', 2022, 1, 0, 6, 0, 1, 0, 1, 0, 0, 0, 0, 1,
        0, 1, 0, 1, 0, 0, 0.000, 0.000, 0.072, -6.9, 0, -17.8, 0),
    ('TOT', 2023, 9, 0, 95, 21, 19, 3, 16, 11, 1, 0, 9, 10,
        10, 28, 1, 9, 0, 0, 0.375, 0.375, 0.165, 1.5, -0.3, -12.3, -0.2),
    ('POR', 2023, 6, 0, 57, 10, 10, 2, 8, 8, 0, 0, 8, 3,
        5, 21, 0, 8, 0, 0, 0.238, 0.238, 0.216, -4.8, -0.4, -17.8, -0.2),
    ('SAS', 2023, 3, 0, 38, 11, 9, 1, 8, 3, 1, 0, 1, 7,
        5, 7, 1, 1, 0, 0, 0.786, 0.786, 0.089, 11.1, 0.1, -3.9, 0),
    ('MIL', 2024, 5, 1, 62, 17, 5, 1, 4, 10, 4, 2, 8, 2,
        6, 12, 1, 5, 4, 6, 0.581, 0.542, 0.160, 9.7, 0, -5.4, 0),
    ('PHX', 2025, 46, 1, 644, 263, 82, 18, 64, 82, 29, 16, 30, 38,
        108, 236, 23, 78, 24, 35, 0.523, 0.506, 0.185, 13.5, 1.1, -0.4, 0.3);
