-- https://www.basketball-reference.com/players/t/templga01.html
-- https://www.nba.com/stats/player/202066
-- https://www.salaryswish.com/players/garrett-temple
-- https://lsusports.net/news/2010/02/08/204883870

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'garrett-temple', 202066, 'Garrett Temple', 'SG', 'SF',
    77, 195, '1986-05-08', 'USA', 'LSU', 'Rio Grande Valley Vipers',
    NULL, NULL, 16, '17', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 59, 16, 1098, 309, 143, 29, 114, 74, 43, 23, 42, 81,
        111, 295, 59, 185, 28, 41, 0.494, 0.476, 0.139, 8.6, 0.8, -2.5, -0.1),
    ('NOP', 2022, 25, 0, 162, 50, 17, 5, 12, 13, 9, 2, 4, 15,
        18, 45, 11, 26, 3, 4, 0.535, 0.522, 0.134, 10.5, 0.3, -1.0, 0.0),
    ('TOR', 2023, 27, 2, 289, 88, 45, 18, 27, 28, 12, 3, 14, 28,
        29, 78, 12, 40, 18, 22, 0.502, 0.449, 0.150, 9.5, 0.2, -4.7, -0.2),
    ('TOR', 2024, 28, 0, 227, 53, 29, 9, 20, 31, 17, 2, 10, 23,
        18, 60, 6, 28, 11, 12, 0.406, 0.350, 0.139, 8.5, 0.2, -3.6, -0.1),
    ('TOR', 2025, 22, 0, 73, 17, 9, 1, 8, 9, 4, 2, 7, 6,
        4, 15, 3, 12, 6, 9, 0.448, 0.367, 0.153, 5.7, 0.0, -4.9, -0.1);
