-- https://www.nba.com/stats/player/203468?PerMode=Totals
-- https://www.basketball-reference.com/players/m/mccolcj01.html
-- https://www.salaryswish.com/players/cj-mccollum

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cj-mccollum', 203468, 'CJ McCollum', 'PG', 'SG',
    75, 190, '1991-09-19', 'USA', 'Lehigh', 'Lehigh',
    2013, 10, 13, '3', 30666666
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 62, 62, 2145, 1370, 269, 53, 216, 315, 70, 22, 127, 121,
        536, 1164, 182, 469, 116, 170, 0.553, 0.539, 0.275, 18.3, 3.6, 1.9, 2.1),
    ('POR', 2021, 36, 36, 1267, 739, 153, 34, 119, 163, 36, 21, 70, 77,
        290, 665, 111, 289, 48, 68, 0.532, 0.520, 0.261, 15.8, 1.0, 0.1, 0.7),
    ('NOP', 2021, 26, 26, 878, 631, 116, 19, 97, 152, 34, 1, 57, 44,
        246, 499, 71, 180, 68, 102, 0.580, 0.564, 0.294, 21.9, 2.6, 4.5, 1.5),
    ('NOP', 2022, 75, 75, 2649, 1568, 328, 55, 273, 429, 70, 38, 183, 153,
        587, 1344, 211, 543, 183, 238, 0.541, 0.515, 0.264, 15.6, 4.3, 0.8, 1.9),
    ('NOP', 2023, 66, 66, 2159, 1322, 286, 39, 247, 305, 62, 41, 110, 126,
        484, 1055, 239, 557, 115, 139, 0.592, 0.572, 0.247, 17.9, 5.9, 3.1, 2.8),
    ('NOP', 2024, 56, 56, 1832, 1183, 212, 42, 170, 227, 46, 24, 106, 124,
        444, 1000, 171, 459, 124, 173, 0.550, 0.529, 0.272, 15.8, 1.5, -1.4, 0.3),
    ('TOT', 2025, 76, 60, 2263, 1424, 252, 62, 190, 293, 64, 35, 135, 144,
        525, 1154, 191, 510, 183, 237, 0.566, 0.538, 0.257, 15.9, 3.0, -0.3, 1.0),
    ('WAS', 2025, 35, 35, 1082, 658, 124, 23, 101, 126, 24, 9, 58, 73,
        240, 529, 96, 244, 82, 102, 0.573, 0.544, 0.244, 15.2, 0.9, -1.5, 0.1),
    ('ATL', 2025, 41, 25, 1182, 766, 128, 39, 89, 167, 40, 26, 77, 71,
        285, 625, 95, 266, 101, 135, 0.560, 0.532, 0.269, 16.5, 2.0, 0.9, 0.9);
