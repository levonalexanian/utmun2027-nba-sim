-- https://www.nba.com/stats/player/1630167
-- https://www.basketball-reference.com/players/t/toppiob01.html
-- https://www.salaryswish.com/players/obi-toppin

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'obi-toppin', 1630167, 'Obi Toppin', 'PF', NULL,
    81, 220, '1998-03-04', 'USA', 'Dayton', 'Dayton',
    2020, 8, 6, '1', 14000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 72, 10, 1230, 648, 268, 69, 199, 77, 25, 33, 56, 102,
        251, 473, 52, 169, 94, 124, 0.614, 0.586, 0.208, 18.3, 3.9, 2, 1.2),
    ('NYK', 2022, 67, 5, 1050, 497, 187, 29, 158, 66, 23, 12, 38, 68,
        187, 419, 85, 247, 38, 47, 0.565, 0.548, 0.195, 13.6, 2.1, -0.5, 0.4),
    ('IND', 2023, 82, 28, 1730, 843, 320, 85, 235, 128, 47, 43, 69, 143,
        332, 579, 102, 253, 77, 100, 0.677, 0.661, 0.168, 16.5, 4.8, 1.5, 1.5),
    ('IND', 2024, 79, 4, 1545, 833, 318, 56, 262, 128, 46, 28, 68, 108,
        317, 599, 110, 301, 89, 114, 0.642, 0.621, 0.201, 17.4, 4.3, 1.7, 1.4),
    ('IND', 2025, 24, 3, 424, 279, 106, 13, 93, 55, 12, 1, 28, 28,
        100, 199, 37, 105, 42, 46, 0.636, 0.595, 0.248, 19.7, 1.1, 3, 0.5);
