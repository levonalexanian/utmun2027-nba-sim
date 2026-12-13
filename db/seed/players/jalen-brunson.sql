-- https://www.basketball-reference.com/players/b/brunsja01.html
-- https://www.nba.com/stats/player/1628973
-- https://www.salaryswish.com/players/jalen-brunson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-brunson', 1628973, 'Jalen Brunson', 'PG', NULL,
    74, 190, '1996-08-31', 'USA', 'Villanova', 'Villanova',
    2018, 33, 8, '11', 34944001
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 79, 61, 2524, 1285, 309, 43, 266, 377, 66, 3, 124, 151,
        506, 1008, 94, 252, 179, 213, 0.583, 0.549, 0.219, 17.1, 7.5, 0.9, 1.9),
    ('NYK', 2022, 68, 68, 2379, 1633, 241, 40, 201, 421, 61, 15, 142, 152,
        587, 1195, 134, 322, 325, 392, 0.597, 0.547, 0.272, 21.2, 8.7, 3.9, 3.5),
    ('NYK', 2023, 77, 77, 2726, 2212, 278, 43, 235, 519, 70, 13, 186, 144,
        790, 1648, 211, 526, 421, 497, 0.592, 0.543, 0.325, 23.4, 11.2, 5.8, 5.4),
    ('NYK', 2024, 65, 65, 2301, 1690, 187, 27, 160, 475, 60, 8, 164, 138,
        585, 1200, 152, 397, 368, 448, 0.605, 0.551, 0.295, 21.6, 8.3, 3.3, 3.1),
    ('NYK', 2025, 74, 74, 2590, 1927, 247, 31, 216, 503, 57, 8, 175, 170,
        689, 1475, 195, 528, 354, 421, 0.580, 0.533, 0.304, 20.1, 8.8, 3.1, 3.3);
