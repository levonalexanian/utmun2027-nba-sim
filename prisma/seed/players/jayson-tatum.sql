-- https://www.basketball-reference.com/players/t/tatumja01.html
-- https://www.nba.com/stats/player/1628369
-- https://www.salaryswish.com/players/jayson-tatum

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jayson-tatum', 1628369, 'Jayson Tatum', 'PF', 'SF',
    80, 210, '1998-03-03', 'USA', 'Duke', 'Duke',
    2017, 3, 9, '0', 54126450
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 76, 76, 2731, 2046, 609, 85, 524, 334, 75, 49, 217, 174,
        708, 1564, 230, 651, 400, 469, 0.578, 0.526, 0.321, 21.8, 9.6, 5.0, 4.8),
    ('BOS', 2022, 74, 74, 2732, 2225, 649, 78, 571, 342, 78, 51, 213, 160,
        727, 1559, 240, 686, 531, 622, 0.607, 0.543, 0.327, 23.7, 10.5, 5.5, 5.1),
    ('BOS', 2023, 74, 74, 2645, 1987, 601, 67, 534, 364, 75, 43, 188, 145,
        672, 1426, 229, 609, 414, 497, 0.604, 0.552, 0.302, 22.3, 10.4, 5.1, 4.7),
    ('BOS', 2024, 72, 72, 2624, 1932, 623, 48, 575, 431, 76, 38, 209, 157,
        662, 1465, 250, 728, 358, 440, 0.582, 0.537, 0.312, 21.7, 9.5, 5.2, 4.8),
    ('BOS', 2025, 16, 16, 522, 348, 160, 8, 152, 85, 22, 3, 39, 26,
        118, 287, 47, 143, 65, 79, 0.541, 0.493, 0.300, 20.3, 1.6, 4.8, 0.9);
