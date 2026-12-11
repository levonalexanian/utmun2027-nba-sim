-- https://www.nba.com/stats/player/1629004
-- https://www.basketball-reference.com/players/m/mykhasv01.html
-- https://www.salaryswish.com/players/sviatoslav-mykhailiuk

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'svi-mykhailiuk', 1629004, 'Svi Mykhailiuk', 'SF', 'SG',
    79, 205, '1997-06-10', 'Ukraine', 'Kansas', 'Kansas',
    2018, 47, 8, '10', 3675000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 56, 5, 716, 255, 92, 20, 72, 45, 26, 4, 32, 54,
        91, 234, 41, 134, 32, 37, 0.509, 0.476, 0.169, 9.6, 0.8, -2.9, -0.2),
    ('TOT', 2022, 32, 8, 468, 222, 53, 15, 38, 53, 15, 4, 24, 23,
        77, 173, 42, 99, 26, 39, 0.584, 0.566, 0.193, 14.0, 0.8, -0.1, 0.2),
    ('NYK', 2022, 13, 0, 40, 21, 7, 0, 7, 1, 1, 0, 2, 1,
        6, 12, 6, 10, 3, 5, 0.739, 0.750, 0.174, 15.8, 0.1, 4.1, 0.1),
    ('CHA', 2022, 19, 8, 428, 201, 46, 15, 31, 52, 14, 4, 22, 22,
        71, 161, 36, 89, 23, 34, 0.571, 0.553, 0.195, 13.8, 0.7, -0.5, 0.2),
    ('BOS', 2023, 41, 2, 413, 162, 51, 11, 40, 35, 11, 1, 12, 19,
        57, 137, 42, 108, 6, 9, 0.575, 0.569, 0.161, 11.7, 0.9, -1.8, 0.0),
    ('UTA', 2024, 38, 13, 760, 334, 90, 22, 68, 76, 19, 7, 52, 43,
        118, 302, 70, 203, 28, 35, 0.526, 0.507, 0.203, 9.8, -0.1, -3.5, -0.3),
    ('UTA', 2025, 50, 41, 1156, 469, 124, 36, 88, 93, 26, 3, 42, 63,
        173, 362, 98, 240, 25, 28, 0.626, 0.613, 0.148, 11.4, 1.1, -1.7, 0.1);
