-- https://www.basketball-reference.com/players/w/willizi02.html
-- https://www.nba.com/stats/player/1630533
-- https://www.salaryswish.com/players/ziaire-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ziaire-williams', 1630533, 'Ziaire Williams', 'SF', NULL,
    81, 185, '2001-09-12', 'USA', 'Stanford', 'Stanford',
    2021, 10, 5, '1', 6250000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 62, 31, 1346, 501, 129, 26, 103, 65, 35, 12, 41, 113,
        191, 424, 76, 242, 43, 55, 0.559, 0.540, 0.149, 9.7, 2.2, -3.0, -0.3),
    ('MEM', 2022, 37, 4, 561, 210, 79, 16, 63, 35, 14, 6, 37, 58,
        84, 196, 25, 97, 17, 22, 0.511, 0.492, 0.180, 7.4, 0.1, -5.6, -0.5),
    ('MEM', 2023, 51, 15, 1038, 420, 180, 35, 145, 75, 36, 9, 66, 85,
        150, 378, 58, 189, 62, 75, 0.511, 0.474, 0.197, 9.3, 0.2, -4.5, -0.6),
    ('BKN', 2024, 63, 45, 1541, 632, 287, 61, 226, 84, 62, 28, 67, 149,
        214, 520, 103, 302, 101, 123, 0.550, 0.511, 0.182, 11.9, 2.1, -2.3, -0.1),
    ('BKN', 2025, 56, 13, 1281, 573, 134, 30, 104, 60, 76, 21, 59, 116,
        184, 433, 86, 251, 119, 140, 0.579, 0.524, 0.189, 12.4, 1.6, -1.7, 0.1);
