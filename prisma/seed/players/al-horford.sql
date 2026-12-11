-- https://www.nba.com/stats/player/201143
-- https://www.basketball-reference.com/players/h/horfoal01.html
-- https://www.salaryswish.com/players/al-horford

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'al-horford', 201143, 'Al Horford', 'C', 'PF',
    80, 240, '1986-06-03', 'Dominican Republic', 'Florida', 'Florida',
    2007, 3, 19, '20', 5685000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 69, 69, 2005, 701, 530, 108, 422, 232, 49, 92, 65, 130,
        266, 569, 89, 265, 80, 95, 0.574, 0.546, 0.148, 16.7, 7.6, 4.3, 3.2),
    ('BOS', 2022, 63, 63, 1922, 616, 390, 73, 317, 189, 30, 61, 37, 121,
        228, 479, 145, 325, 15, 21, 0.631, 0.627, 0.119, 13.8, 6.3, 3.3, 2.5),
    ('BOS', 2023, 65, 33, 1740, 562, 413, 82, 331, 168, 38, 62, 48, 93,
        214, 419, 108, 258, 26, 30, 0.650, 0.640, 0.120, 15, 6.2, 3.6, 2.5),
    ('BOS', 2024, 60, 42, 1659, 538, 369, 79, 290, 128, 36, 51, 46, 81,
        195, 461, 114, 314, 34, 38, 0.563, 0.547, 0.138, 12.9, 4.4, 1.2, 1.3),
    ('GSW', 2025, 45, 13, 969, 372, 219, 44, 175, 116, 30, 51, 42, 51,
        138, 324, 74, 205, 22, 26, 0.554, 0.540, 0.165, 14.7, 2.1, 1.6, 0.9);
