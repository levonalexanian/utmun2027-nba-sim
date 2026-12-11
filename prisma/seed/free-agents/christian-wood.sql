-- https://www.nba.com/stats/player/1626174
-- https://www.basketball-reference.com/players/w/woodch01.html
-- https://www.salaryswish.com/players/christian-wood
-- https://basketball.realgm.com/player/Christian-Wood/Summary/41451

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'christian-wood', 1626174, 'Christian Wood', 'PF', 'C',
    80, 214, '1995-09-27', 'USA', 'UNLV', NULL,
    NULL, NULL, 9, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 68, 67, 2094, 1218, 686, 110, 576, 155, 54, 65, 126, 171,
        440, 878, 131, 336, 207, 332, 0.5947, 0.5757, 0.233, 19.1, 4.9, 1.6, 1.9),
    ('DAL', 2022, 67, 17, 1738, 1114, 491, 87, 404, 121, 30, 72, 121, 169,
        396, 769, 105, 279, 217, 281, 0.6240, 0.5832, 0.264, 20.6, 4.8, 1.7, 1.6),
    ('LAL', 2023, 50, 1, 872, 347, 254, 39, 215, 49, 16, 33, 50, 72,
        123, 264, 35, 114, 66, 94, 0.5682, 0.5322, 0.176, 12.3, 1.2, -2.8, -0.2);
