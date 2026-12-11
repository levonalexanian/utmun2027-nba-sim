-- https://www.nba.com/stats/player/1629012
-- https://www.basketball-reference.com/players/s/sextoco01.html
-- https://www.salaryswish.com/players/collin-sexton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'collin-sexton', 1629012, 'Collin Sexton', 'SG', 'PG',
    75, 190, '1999-01-04', 'USA', 'Alabama', 'Alabama',
    2018, 8, 8, '2', 18975000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 11, 11, 316, 176, 36, 13, 23, 23, 10, 0, 31, 25,
        68, 151, 11, 45, 29, 39, 0.523, 0.487, 0.279, 11.2, -0.1, -4.1, -0.2),
    ('UTA', 2022, 48, 15, 1145, 685, 105, 37, 68, 138, 27, 6, 85, 112,
        237, 468, 48, 122, 163, 199, 0.616, 0.558, 0.234, 15.9, 2.5, -1.3, 0.2),
    ('UTA', 2023, 78, 51, 2075, 1458, 205, 71, 134, 383, 62, 18, 165, 154,
        506, 1038, 128, 325, 318, 370, 0.607, 0.549, 0.275, 19.9, 5.5, 1.9, 2),
    ('UTA', 2024, 63, 61, 1758, 1159, 171, 60, 111, 264, 47, 6, 160, 144,
        416, 867, 110, 271, 217, 251, 0.593, 0.543, 0.270, 16.6, 2.4, -0.6, 0.6),
    ('TOT', 2025, 68, 22, 1614, 1050, 155, 41, 114, 223, 76, 10, 141, 144,
        360, 742, 112, 279, 218, 255, 0.615, 0.561, 0.259, 17.4, 3.9, 0.6, 1.1),
    ('CHA', 2025, 42, 12, 938, 596, 80, 18, 62, 157, 36, 7, 89, 75,
        202, 414, 57, 145, 135, 154, 0.619, 0.557, 0.257, 17.7, 2.8, 1.2, 0.7),
    ('CHI', 2025, 26, 10, 676, 454, 75, 23, 52, 66, 40, 3, 52, 69,
        158, 328, 55, 134, 83, 101, 0.609, 0.566, 0.262, 17, 1.2, -0.2, 0.3);
