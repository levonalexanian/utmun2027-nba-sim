-- https://www.nba.com/stats/player/1627832
-- https://www.basketball-reference.com/players/v/vanvlfr01.html
-- https://www.salaryswish.com/players/fred-vanvleet
-- https://goshockers.com/news/2016/7/18/mens-basketball-vanvleet-signs-multi-year-deal-with-raptors.aspx

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'fred-vanvleet', 1627832, 'Fred VanVleet', 'PG', NULL,
    72, 197, '1994-02-25', 'USA', 'Wichita State', 'Wichita State',
    2016, NULL, 9, '5', 25000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 65, 65, 2462, 1320, 289, 44, 245, 434, 111, 35, 170, 162,
        442, 1097, 242, 642, 194, 222, 0.552, 0.513, 0.237, 17.3, 6.7, 3.6, 3.5),
    ('TOR', 2022, 69, 69, 2535, 1335, 280, 30, 250, 495, 123, 38, 140, 193,
        437, 1112, 207, 606, 254, 283, 0.540, 0.486, 0.232, 17, 6.5, 2.5, 2.9),
    ('HOU', 2023, 73, 73, 2684, 1270, 278, 33, 245, 589, 101, 59, 126, 183,
        423, 1018, 227, 586, 197, 229, 0.568, 0.527, 0.197, 16.7, 8.4, 3.4, 3.6),
    ('HOU', 2024, 60, 60, 2111, 844, 221, 32, 189, 333, 94, 25, 87, 140,
        287, 759, 159, 461, 111, 137, 0.515, 0.483, 0.177, 12.8, 5.2, 0.9, 1.5);
