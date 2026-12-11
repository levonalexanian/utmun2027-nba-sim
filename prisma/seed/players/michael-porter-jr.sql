-- https://www.basketball-reference.com/players/p/portemi01.html
-- https://www.nba.com/stats/player/1629008
-- https://www.salaryswish.com/players/michael-porterjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'michael-porter-jr', 1629008, 'Michael Porter Jr.', 'SF', NULL,
    82, 218, '1998-06-29', 'USA', 'Missouri', 'Missouri',
    2018, 14, 7, '17', 38333050
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 9, 9, 265, 89, 59, 9, 50, 17, 10, 2, 12, 16,
        37, 103, 10, 48, 5, 9, 0.416, 0.408, 0.197, 7.5, -0.2, -3.5, -0.1),
    ('DEN', 2022, 62, 62, 1798, 1080, 341, 64, 277, 65, 37, 29, 68, 119,
        398, 817, 188, 454, 96, 120, 0.621, 0.602, 0.227, 16.8, 4.3, 0.2, 1.0),
    ('DEN', 2023, 81, 81, 2565, 1356, 565, 106, 459, 122, 42, 53, 92, 148,
        522, 1079, 220, 554, 92, 110, 0.601, 0.586, 0.207, 15.5, 6.2, 0.1, 1.3),
    ('DEN', 2024, 77, 77, 2593, 1398, 540, 138, 402, 165, 50, 38, 104, 157,
        528, 1048, 193, 489, 149, 194, 0.617, 0.596, 0.202, 16.2, 6.4, -0.1, 1.2),
    ('BKN', 2025, 52, 52, 1689, 1259, 367, 69, 298, 158, 55, 13, 122, 116,
        444, 958, 176, 485, 195, 227, 0.595, 0.555, 0.305, 19.9, 2.9, 3.0, 2.1);
