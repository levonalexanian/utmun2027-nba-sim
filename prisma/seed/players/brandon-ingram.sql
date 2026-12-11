-- https://www.basketball-reference.com/players/i/ingrabr01.html
-- https://www.nba.com/stats/player/1627742
-- https://www.salaryswish.com/players/brandon-ingram

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brandon-ingram', 1627742, 'Brandon Ingram', 'SF', 'PF',
    80, 190, '1997-09-02', 'USA', 'Duke', 'Duke',
    2016, 2, 10, '3', 38095238
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 55, 55, 1869, 1246, 320, 35, 285, 307, 34, 26, 151, 119,
        453, 983, 74, 226, 266, 322, 0.554, 0.498, 0.293, 18.7, 3.9, 2.0, 1.9),
    ('NOP', 2022, 45, 45, 1538, 1112, 246, 23, 223, 262, 32, 19, 148, 116,
        404, 835, 64, 164, 240, 272, 0.582, 0.522, 0.308, 19.2, 3.5, 1.7, 1.5),
    ('NOP', 2023, 64, 64, 2103, 1332, 324, 43, 281, 363, 50, 40, 163, 145,
        500, 1017, 86, 242, 246, 307, 0.578, 0.534, 0.272, 18.2, 5.1, 1.2, 1.7),
    ('NOP', 2024, 18, 18, 595, 400, 100, 17, 83, 93, 16, 11, 69, 45,
        155, 333, 43, 115, 47, 55, 0.560, 0.530, 0.302, 16.0, 0.0, -0.3, 0.3),
    ('TOR', 2025, 77, 77, 2604, 1655, 430, 63, 367, 284, 58, 55, 187, 148,
        614, 1288, 135, 353, 292, 356, 0.573, 0.529, 0.269, 16.3, 4.6, 0.5, 1.7);
