-- https://www.basketball-reference.com/players/b/bridgmi01.html
-- https://www.nba.com/stats/player/1628969
-- https://www.salaryswish.com/players/mikal-bridges

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mikal-bridges', 1628969, 'Mikal Bridges', 'SF', 'SG',
    78, 209, '1996-08-30', 'USA', 'Villanova', 'Villanova',
    2018, 10, 8, '25', 24900000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 82, 82, 2854, 1162, 347, 74, 273, 185, 96, 36, 68, 150,
        458, 858, 115, 312, 131, 157, 0.627, 0.601, 0.150, 14.4, 8.9, 1.6, 2.6),
    ('TOT', 2022, 83, 83, 2963, 1671, 364, 79, 285, 273, 91, 61, 127, 159,
        593, 1267, 169, 442, 316, 353, 0.587, 0.535, 0.226, 16.8, 7.5, 1.7, 2.8),
    ('PHX', 2022, 56, 56, 2040, 965, 243, 56, 187, 201, 65, 45, 78, 115,
        354, 764, 101, 261, 156, 174, 0.574, 0.529, 0.192, 14.8, 4.9, 1.0, 1.6),
    ('BKN', 2022, 27, 27, 923, 706, 121, 23, 98, 72, 26, 16, 49, 44,
        239, 503, 68, 181, 160, 179, 0.607, 0.543, 0.303, 21.3, 2.5, 3.3, 1.2),
    ('BKN', 2023, 82, 82, 2854, 1606, 372, 68, 304, 299, 81, 30, 164, 116,
        564, 1294, 220, 592, 258, 317, 0.560, 0.521, 0.243, 14.9, 4.2, -0.4, 1.2),
    ('NYK', 2024, 82, 82, 3036, 1444, 259, 71, 188, 306, 75, 43, 132, 127,
        592, 1183, 164, 463, 96, 118, 0.585, 0.570, 0.196, 14.0, 5.7, -0.5, 1.2),
    ('NYK', 2025, 82, 82, 2692, 1181, 312, 79, 233, 304, 107, 62, 83, 160,
        472, 963, 156, 420, 81, 98, 0.587, 0.571, 0.173, 15.3, 8.0, 2.7, 3.2);
