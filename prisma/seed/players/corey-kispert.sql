-- https://www.nba.com/stats/player/1630557?PerMode=Totals
-- https://www.basketball-reference.com/players/k/kispeco01.html
-- https://www.salaryswish.com/players/corey-kispert

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'corey-kispert', 1630557, 'Corey Kispert', 'SF', NULL,
    78, 224, '1999-03-03', 'USA', 'Gonzaga', 'Gonzaga',
    2021, 15, 5, '24', 13975000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 77, 36, 1801, 634, 209, 53, 156, 85, 35, 22, 50, 93,
        234, 514, 112, 320, 54, 62, 0.586, 0.564, 0.146, 10.9, 2.3, -2.3, -0.1),
    ('WAS', 2022, 74, 45, 2093, 820, 207, 33, 174, 87, 32, 9, 55, 97,
        291, 585, 163, 384, 75, 88, 0.657, 0.637, 0.141, 11.5, 3.8, -1.5, 0.2),
    ('WAS', 2023, 80, 22, 2067, 1070, 225, 30, 195, 156, 41, 16, 98, 141,
        386, 794, 184, 480, 114, 157, 0.620, 0.602, 0.196, 12.8, 2.1, -2.1, -0.1),
    ('WAS', 2024, 61, 0, 1602, 705, 181, 36, 145, 103, 26, 14, 64, 98,
        255, 565, 120, 330, 75, 88, 0.584, 0.558, 0.175, 11.0, 1.1, -3.7, -0.7),
    ('TOT', 2025, 58, 10, 1080, 532, 132, 27, 105, 92, 16, 9, 45, 60,
        184, 394, 87, 237, 77, 97, 0.609, 0.577, 0.186, 13.1, 1.8, -1.9, 0.0),
    ('WAS', 2025, 19, 2, 370, 174, 44, 6, 38, 32, 8, 3, 14, 20,
        59, 119, 30, 76, 26, 34, 0.649, 0.622, 0.167, 14.0, 0.6, -1.1, 0.1),
    ('ATL', 2025, 39, 8, 710, 358, 88, 21, 67, 60, 8, 6, 31, 40,
        125, 275, 57, 161, 51, 63, 0.591, 0.558, 0.196, 12.6, 1.2, -2.3, -0.1);
