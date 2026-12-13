-- https://www.basketball-reference.com/players/l/lowryky01.html
-- https://www.nba.com/stats/player/200768
-- https://www.salaryswish.com/players/kyle-lowry

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyle-lowry', 200768, 'Kyle Lowry', 'PG', NULL,
    72, 196, '1986-03-25', 'USA', 'Villanova', 'Villanova',
    2006, 24, 20, '7', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 63, 63, 2133, 844, 282, 33, 249, 474, 67, 17, 168, 177,
        276, 627, 144, 382, 148, 174, 0.600, 0.555, 0.182, 15.0, 6.4, 2.0, 2.1),
    ('MIA', 2022, 55, 44, 1718, 615, 225, 43, 182, 281, 57, 21, 103, 143,
        196, 485, 107, 310, 116, 135, 0.565, 0.514, 0.167, 12.6, 3.4, 0.2, 0.9),
    ('TOT', 2023, 60, 55, 1690, 487, 194, 34, 160, 253, 59, 21, 85, 146,
        163, 377, 98, 250, 63, 75, 0.594, 0.562, 0.129, 10.9, 3.5, -1.0, 0.4),
    ('MIA', 2023, 37, 35, 1037, 303, 129, 25, 104, 147, 39, 15, 53, 94,
        103, 242, 62, 161, 35, 42, 0.582, 0.554, 0.135, 10.9, 2.2, -0.8, 0.3),
    ('PHI', 2023, 23, 20, 653, 184, 65, 9, 56, 106, 20, 6, 32, 52,
        60, 135, 36, 89, 28, 33, 0.615, 0.578, 0.120, 11.0, 1.4, -1.3, 0.1),
    ('PHI', 2024, 35, 12, 659, 138, 67, 11, 56, 96, 33, 11, 21, 62,
        41, 117, 29, 88, 27, 33, 0.525, 0.474, 0.101, 9.8, 1.0, -1.3, 0.1),
    ('PHI', 2025, 14, 0, 118, 17, 9, 0, 9, 11, 2, 2, 4, 8,
        4, 25, 4, 25, 5, 6, 0.308, 0.240, 0.113, 1.4, -0.2, -10.4, -0.3);
