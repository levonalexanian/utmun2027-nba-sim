-- https://www.nba.com/stats/player/1630530
-- https://www.basketball-reference.com/players/m/murphtr02.html
-- https://www.salaryswish.com/players/trey-murphy-iii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'trey-murphy-iii', 1630530, 'Trey Murphy III', 'SF', NULL,
    80, 206, '2000-06-18', 'USA', 'Virginia', 'Virginia',
    2021, 17, 5, '25', 25000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 62, 1, 864, 334, 147, 47, 100, 38, 23, 7, 16, 60,
        109, 277, 71, 186, 45, 51, 0.558, 0.522, 0.157, 12.5, 1.9, -1.2, 0.2),
    ('NOP', 2022, 79, 65, 2448, 1148, 281, 59, 222, 112, 89, 43, 61, 155,
        387, 800, 202, 497, 172, 190, 0.650, 0.610, 0.166, 15.2, 7.6, 1.8, 2.3),
    ('NOP', 2023, 57, 23, 1690, 842, 280, 42, 238, 124, 51, 28, 34, 70,
        275, 621, 169, 445, 123, 151, 0.612, 0.579, 0.186, 16.3, 5.4, 2.5, 1.9),
    ('NOP', 2024, 53, 51, 1854, 1124, 268, 47, 221, 188, 56, 39, 103, 112,
        381, 839, 158, 438, 204, 230, 0.598, 0.548, 0.237, 17.3, 3.5, 0.8, 1.3),
    ('NOP', 2025, 66, 66, 2341, 1420, 377, 63, 314, 250, 99, 24, 120, 138,
        494, 1050, 214, 565, 218, 246, 0.613, 0.572, 0.227, 18.3, 6, 2.4, 2.6);
