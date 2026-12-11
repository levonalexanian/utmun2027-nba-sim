-- https://www.nba.com/stats/player/1631104
-- https://www.basketball-reference.com/players/w/weslebl01.html
-- https://www.salaryswish.com/players/blake-wesley

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'blake-wesley', 1631104, 'Blake Wesley', 'SG', 'PG',
    76, 190, '2003-03-16', 'USA', 'Notre Dame', 'Notre Dame',
    2022, 25, 4, '1', 5726328
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2022, 37, 1, 669, 184, 82, 12, 70, 98, 25, 5, 65, 67,
        69, 215, 20, 52, 26, 44, 0.393, 0.367, 0.185, 3.5, -1.6, -9.6, -1.3),
    ('SAS', 2023, 61, 3, 876, 268, 94, 18, 76, 166, 29, 9, 55, 89,
        102, 215, 12, 55, 52, 78, 0.537, 0.502, 0.147, 10.1, 0.9, -4.0, -0.4),
    ('SAS', 2024, 58, 0, 683, 217, 61, 17, 44, 114, 37, 6, 54, 46,
        81, 186, 17, 58, 38, 61, 0.510, 0.481, 0.167, 9.9, 0.2, -4.2, -0.4),
    ('POR', 2025, 31, 0, 361, 148, 39, 8, 31, 62, 16, 5, 31, 34,
        56, 124, 10, 36, 26, 47, 0.511, 0.492, 0.198, 10.8, 0.3, -3.6, -0.1);
