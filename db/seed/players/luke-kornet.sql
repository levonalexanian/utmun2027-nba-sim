-- https://www.nba.com/stats/player/1628436
-- https://www.basketball-reference.com/players/k/kornelu01.html
-- https://www.salaryswish.com/players/luke-kornet
-- https://basketball.realgm.com/player/Luke-Kornet/Summary/56697

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'luke-kornet', 1628436, 'Luke Kornet', 'C', NULL,
    85, 250, '1995-07-15', 'USA', 'Vanderbilt', 'Vanderbilt',
    2017, NULL, 9, '7', 11000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 15, 0, 103, 30, 29, 13, 16, 9, 3, 3, 0, 9,
        13, 27, 0, 5, 4, 6, 0.506, 0.481, 0.127, 16.6, 0.4, -0.5, 0),
    ('BOS', 2021, 12, 0, 85, 26, 25, 10, 15, 8, 3, 2, 0, 7,
        12, 21, 0, 4, 2, 3, 0.582, 0.571, 0.116, 18.8, 0.4, 2.1, 0.1),
    ('CLE', 2021, 2, 0, 15, 4, 3, 2, 1, 1, 0, 1, 0, 1,
        1, 5, 0, 1, 2, 3, 0.316, 0.200, 0.186, 8.7, 0, -9.9, 0),
    ('MIL', 2021, 1, 0, 3, 0, 1, 1, 0, 0, 0, 0, 0, 1,
        0, 1, 0, 0, 0, 0, 0.000, 0.000, 0.142, -5, 0, -24.7, 0),
    ('BOS', 2022, 69, 0, 804, 261, 197, 86, 111, 53, 11, 46, 25, 81,
        113, 170, 3, 13, 32, 39, 0.697, 0.674, 0.115, 16.7, 3.3, 1, 0.6),
    ('BOS', 2023, 63, 7, 983, 334, 261, 118, 143, 67, 23, 61, 21, 77,
        142, 203, 1, 1, 49, 54, 0.736, 0.702, 0.110, 19.8, 5.1, 3.4, 1.3),
    ('BOS', 2024, 73, 16, 1361, 441, 388, 190, 198, 117, 36, 71, 31, 119,
        187, 280, 0, 3, 67, 97, 0.683, 0.668, 0.114, 19.6, 7, 3.3, 1.8),
    ('SAS', 2025, 68, 25, 1430, 444, 414, 181, 233, 126, 32, 65, 28, 120,
        175, 272, 0, 0, 94, 114, 0.689, 0.643, 0.103, 17.9, 6.9, 3.6, 2);
