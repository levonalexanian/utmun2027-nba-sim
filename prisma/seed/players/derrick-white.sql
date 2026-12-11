-- https://www.basketball-reference.com/players/w/whitede01.html
-- https://www.nba.com/stats/player/1628401
-- https://www.salaryswish.com/players/derrick-white

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'derrick-white', 1628401, 'Derrick White', 'SG', 'PG',
    76, 190, '1994-07-02', 'USA', 'Colorado', 'Colorado',
    2017, 29, 9, '9', 26350000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 75, 52, 2199, 992, 261, 38, 223, 366, 64, 58, 119, 172,
        337, 800, 115, 369, 203, 235, 0.549, 0.493, 0.199, 14.8, 5.1, 0.9, 1.6),
    ('SAS', 2021, 49, 48, 1486, 706, 173, 25, 148, 274, 49, 42, 87, 116,
        243, 570, 81, 258, 139, 160, 0.551, 0.497, 0.207, 15.7, 3.3, 1.8, 1.4),
    ('BOS', 2021, 26, 4, 713, 286, 88, 13, 75, 92, 15, 16, 32, 56,
        94, 230, 34, 111, 64, 75, 0.544, 0.483, 0.182, 12.9, 1.8, -0.9, 0.2),
    ('BOS', 2022, 82, 70, 2319, 1017, 293, 52, 241, 321, 54, 76, 95, 177,
        350, 758, 149, 391, 168, 192, 0.604, 0.560, 0.177, 15.4, 7.4, 2.4, 2.6),
    ('BOS', 2023, 73, 73, 2381, 1107, 310, 51, 259, 377, 74, 87, 112, 152,
        387, 839, 196, 495, 137, 152, 0.611, 0.578, 0.186, 16.9, 8.5, 3.8, 3.5),
    ('BOS', 2024, 76, 76, 2574, 1248, 341, 67, 274, 361, 72, 80, 131, 138,
        424, 959, 265, 691, 135, 161, 0.606, 0.580, 0.198, 16.6, 8.5, 3.5, 3.6),
    ('BOS', 2025, 77, 77, 2625, 1267, 339, 86, 253, 414, 88, 98, 134, 119,
        437, 1108, 209, 640, 184, 204, 0.529, 0.489, 0.220, 16.0, 7.0, 3.2, 3.5);
