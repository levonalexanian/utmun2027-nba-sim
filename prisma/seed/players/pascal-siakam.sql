-- https://www.nba.com/stats/player/1627783
-- https://www.basketball-reference.com/players/s/siakapa01.html
-- https://www.salaryswish.com/players/pascal-siakam

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pascal-siakam', 1627783, 'Pascal Siakam', 'PF', NULL,
    80, 245, '1994-04-02', 'Cameroon', 'New Mexico State', 'New Mexico State',
    2016, 27, 10, '43', 45550512
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 68, 68, 2578, 1551, 580, 128, 452, 360, 85, 42, 181, 225,
        596, 1207, 75, 218, 284, 379, 0.565, 0.525, 0.258, 20.3, 8.1, 3.5, 3.6),
    ('TOR', 2022, 71, 71, 2652, 1720, 556, 131, 425, 415, 65, 36, 169, 228,
        630, 1313, 93, 287, 367, 474, 0.565, 0.515, 0.272, 20.3, 7.8, 3.1, 3.4),
    ('TOT', 2023, 80, 80, 2657, 1737, 565, 139, 426, 342, 63, 25, 141, 193,
        681, 1271, 85, 246, 290, 396, 0.601, 0.569, 0.253, 19.7, 6.9, 1.9, 2.7),
    ('TOR', 2023, 39, 39, 1354, 865, 246, 54, 192, 190, 32, 10, 83, 87,
        325, 623, 46, 145, 169, 223, 0.600, 0.559, 0.253, 18.8, 3, 1.4, 1.2),
    ('IND', 2023, 41, 41, 1303, 872, 319, 85, 234, 152, 31, 15, 58, 106,
        356, 648, 39, 101, 121, 173, 0.602, 0.579, 0.252, 20.7, 3.9, 2.5, 1.5),
    ('IND', 2024, 78, 78, 2548, 1578, 540, 133, 407, 263, 70, 42, 109, 189,
        613, 1182, 126, 324, 226, 308, 0.599, 0.572, 0.242, 19.2, 7.5, 1.7, 2.4),
    ('IND', 2025, 62, 62, 2057, 1485, 411, 89, 322, 236, 69, 25, 138, 147,
        559, 1155, 105, 293, 262, 378, 0.562, 0.529, 0.301, 18.6, 2.6, 0.7, 1.4);
