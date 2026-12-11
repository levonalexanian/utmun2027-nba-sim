-- https://www.nba.com/stats/player/1630192
-- https://www.basketball-reference.com/players/n/nnajize01.html
-- https://www.salaryswish.com/players/zeke-nnaji

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zeke-nnaji', 1630192, 'Zeke Nnaji', 'PF', NULL,
    82, 240, '2001-01-09', 'USA', 'Arizona', 'Arizona',
    2020, 22, 6, '22', 8177778
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 41, 1, 698, 270, 147, 56, 91, 17, 16, 13, 23, 79,
        96, 186, 37, 80, 41, 65, 0.629, 0.616, 0.149, 13.5, 1.8, -2.2, 0.0),
    ('DEN', 2022, 53, 5, 728, 277, 138, 65, 73, 18, 17, 23, 31, 105,
        110, 196, 17, 65, 40, 62, 0.620, 0.605, 0.152, 12.5, 1.6, -3.7, -0.3),
    ('DEN', 2023, 58, 0, 576, 186, 126, 61, 65, 32, 15, 38, 27, 81,
        69, 149, 6, 23, 42, 62, 0.528, 0.483, 0.154, 12.4, 1.2, -3.7, -0.2),
    ('DEN', 2024, 57, 4, 608, 184, 90, 33, 57, 23, 25, 38, 14, 62,
        70, 141, 17, 52, 27, 44, 0.574, 0.557, 0.122, 12.0, 1.2, -1.3, 0.1),
    ('DEN', 2025, 52, 4, 626, 190, 136, 33, 103, 29, 17, 24, 27, 71,
        71, 151, 14, 54, 34, 44, 0.558, 0.517, 0.137, 10.3, 0.9, -3.5, -0.3);
