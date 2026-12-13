-- https://www.nba.com/stats/player/1628975?PerMode=Totals
-- https://www.basketball-reference.com/players/c/carteje01.html
-- https://www.salaryswish.com/players/jevon-carter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jevon-carter', 1628975, 'Jevon Carter', 'PG', NULL,
    72, 190, '1995-09-14', 'USA', 'West Virginia', 'West Virginia',
    2018, 32, 8, '2', 7978149
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 66, 3, 905, 277, 110, 14, 96, 96, 24, 14, 34, 67,
        98, 253, 66, 170, 15, 18, 0.531, 0.518, 0.140, 9.6, 1.2, -2.2, -0.1),
    ('BKN', 2021, 46, 1, 552, 165, 67, 9, 58, 46, 14, 10, 26, 45,
        58, 174, 42, 127, 7, 10, 0.462, 0.454, 0.159, 6.5, -0.1, -4.4, -0.3),
    ('MIL', 2021, 20, 2, 353, 112, 43, 5, 38, 50, 10, 4, 8, 22,
        40, 79, 24, 43, 8, 8, 0.679, 0.658, 0.109, 14.4, 1.2, 1.2, 0.3),
    ('MIL', 2022, 81, 39, 1812, 651, 202, 35, 167, 197, 66, 29, 78, 158,
        239, 565, 142, 337, 31, 38, 0.560, 0.549, 0.153, 10.9, 3.5, -0.6, 0.6),
    ('CHI', 2023, 72, 0, 1004, 357, 60, 11, 49, 94, 37, 16, 36, 71,
        138, 365, 77, 234, 4, 7, 0.485, 0.484, 0.177, 8.5, 0.2, -4.0, -0.5),
    ('CHI', 2024, 36, 1, 321, 153, 39, 4, 35, 40, 13, 3, 11, 15,
        55, 146, 35, 105, 8, 10, 0.509, 0.497, 0.210, 12.2, 0.3, -2.1, 0.0),
    ('TOT', 2025, 53, 1, 867, 339, 89, 14, 75, 87, 40, 10, 36, 57,
        123, 307, 78, 215, 15, 19, 0.537, 0.528, 0.170, 10.7, 0.9, -1.1, 0.2),
    ('CHI', 2025, 23, 0, 254, 124, 26, 5, 21, 19, 13, 2, 11, 19,
        41, 103, 32, 78, 10, 10, 0.577, 0.553, 0.194, 12.3, 0.3, -1.0, 0.1),
    ('ORL', 2025, 30, 1, 613, 215, 63, 9, 54, 68, 27, 8, 25, 38,
        82, 204, 46, 137, 5, 9, 0.517, 0.515, 0.160, 10.0, 0.6, -1.1, 0.1);
