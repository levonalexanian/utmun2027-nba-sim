-- https://www.nba.com/stats/player/1629631
-- https://www.basketball-reference.com/players/h/huntede01.html
-- https://www.salaryswish.com/players/deandre-hunter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deandre-hunter', 1629631, 'De''Andre Hunter', 'SF', NULL,
    79, 221, '1997-12-02', 'USA', 'Virginia', 'Virginia',
    2019, 4, 7, '15', 23303571
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 53, 52, 1577, 709, 176, 26, 150, 68, 36, 21, 69, 155,
        254, 575, 74, 195, 127, 166, 0.547, 0.506, 0.199, 10.6, 1.1, -3.9, -0.8),
    ('ATL', 2022, 67, 67, 2126, 1029, 284, 46, 238, 94, 35, 17, 82, 199,
        379, 822, 100, 286, 171, 207, 0.563, 0.522, 0.197, 11.5, 2.5, -3.3, -0.7),
    ('ATL', 2023, 57, 37, 1681, 891, 222, 31, 191, 87, 40, 16, 83, 146,
        304, 663, 117, 304, 166, 196, 0.595, 0.547, 0.206, 12.7, 2.2, -2.4, -0.2),
    ('TOT', 2024, 64, 9, 1740, 1088, 258, 44, 214, 92, 50, 13, 82, 155,
        358, 762, 157, 388, 215, 254, 0.623, 0.573, 0.228, 15.9, 4.4, 0.4, 1),
    ('ATL', 2024, 37, 4, 1064, 702, 145, 27, 118, 57, 31, 5, 59, 88,
        227, 492, 97, 247, 151, 176, 0.616, 0.560, 0.242, 15.8, 2.2, -0.4, 0.4),
    ('CLE', 2024, 27, 5, 676, 386, 113, 17, 96, 35, 19, 8, 23, 67,
        131, 270, 60, 141, 64, 78, 0.634, 0.596, 0.205, 16.2, 2.2, 1.6, 0.6),
    ('TOT', 2025, 45, 25, 1176, 615, 185, 30, 155, 90, 30, 6, 75, 112,
        208, 501, 75, 246, 124, 143, 0.545, 0.490, 0.229, 11.4, 1.1, -3.9, -0.6),
    ('CLE', 2025, 43, 23, 1125, 600, 182, 29, 153, 89, 30, 6, 71, 107,
        204, 482, 73, 237, 119, 137, 0.553, 0.499, 0.229, 12.1, 1.3, -3.4, -0.4),
    ('SAC', 2025, 2, 2, 51, 15, 3, 1, 2, 1, 0, 0, 4, 5,
        4, 19, 2, 9, 5, 6, 0.347, 0.263, 0.214, -3.4, -0.2, -16.5, -0.2);
