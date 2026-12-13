-- https://www.basketball-reference.com/players/b/barrerj01.html
-- https://www.nba.com/stats/player/1629628
-- https://www.salaryswish.com/players/rj-barrett

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'rj-barrett', 1629628, 'RJ Barrett', 'SF', 'SG',
    78, 214, '2000-06-14', 'Canada', 'Duke', 'Duke',
    2019, 3, 7, '9', 27705357
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 70, 70, 2417, 1402, 408, 66, 342, 208, 43, 16, 151, 142,
        487, 1194, 138, 404, 290, 406, 0.511, 0.466, 0.276, 13.7, 2.3, -1.6, 0.2),
    ('NYK', 2022, 73, 73, 2475, 1431, 368, 60, 308, 201, 31, 15, 164, 179,
        510, 1176, 121, 390, 290, 392, 0.531, 0.485, 0.262, 12.9, 2.2, -3.1, -0.7),
    ('TOT', 2023, 58, 58, 1838, 1170, 315, 53, 262, 193, 31, 22, 126, 129,
        436, 880, 90, 250, 208, 291, 0.580, 0.547, 0.265, 16.4, 2.9, -0.8, 0.6),
    ('NYK', 2023, 26, 26, 766, 474, 111, 19, 92, 63, 12, 9, 47, 45,
        164, 388, 43, 130, 103, 124, 0.536, 0.478, 0.276, 14.3, 1.1, -2.0, 0.0),
    ('TOR', 2023, 32, 32, 1072, 696, 204, 34, 170, 130, 19, 13, 79, 84,
        272, 492, 47, 120, 105, 167, 0.615, 0.601, 0.257, 17.8, 1.7, 0.1, 0.6),
    ('TOR', 2024, 58, 58, 1869, 1223, 366, 61, 305, 314, 46, 17, 166, 137,
        460, 982, 107, 306, 196, 311, 0.547, 0.523, 0.287, 16.5, 2.4, 0.6, 1.2),
    ('TOR', 2025, 57, 57, 1726, 1098, 300, 55, 245, 189, 42, 19, 99, 147,
        401, 816, 96, 283, 200, 279, 0.585, 0.550, 0.258, 17.0, 4.0, 0.2, 1.0);
