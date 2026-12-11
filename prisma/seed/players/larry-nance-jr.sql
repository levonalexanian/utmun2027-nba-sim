-- https://www.nba.com/stats/player/1626204
-- https://www.basketball-reference.com/players/n/nancela02.html
-- https://www.salaryswish.com/players/larry-nancejr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'larry-nance-jr', 1626204, 'Larry Nance Jr.', 'PF', 'C',
    78, 245, '1993-01-01', 'USA', 'Wyoming', 'Wyoming',
    2015, 27, 11, '22', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 46, 11, 1040, 321, 248, 72, 176, 81, 43, 20, 37, 84,
        129, 247, 23, 70, 40, 57, 0.590, 0.569, 0.128, 14.4, 2.3, -0.1, 0.5),
    ('POR', 2021, 37, 11, 858, 255, 209, 58, 151, 73, 38, 13, 27, 67,
        102, 198, 19, 62, 32, 49, 0.581, 0.563, 0.124, 14.4, 1.9, 0.3, 0.5),
    ('NOP', 2021, 9, 0, 182, 66, 39, 14, 25, 8, 5, 7, 10, 17,
        27, 49, 4, 8, 8, 8, 0.628, 0.592, 0.147, 14.2, 0.4, -1.9, 0),
    ('NOP', 2022, 65, 1, 1381, 441, 354, 106, 248, 119, 56, 37, 42, 133,
        186, 305, 14, 42, 55, 79, 0.649, 0.633, 0.119, 16, 4.9, 2, 1.4),
    ('NOP', 2023, 61, 0, 1216, 350, 307, 94, 213, 113, 61, 19, 49, 98,
        138, 241, 27, 65, 47, 61, 0.653, 0.629, 0.113, 14.9, 4.1, 2, 1.2),
    ('ATL', 2024, 24, 3, 463, 203, 103, 23, 80, 38, 20, 13, 16, 37,
        80, 155, 34, 76, 9, 13, 0.632, 0.626, 0.157, 16, 1.3, 1.8, 0.4),
    ('CLE', 2025, 35, 3, 449, 131, 93, 29, 64, 34, 21, 6, 20, 55,
        52, 124, 21, 63, 6, 13, 0.505, 0.504, 0.140, 9.5, 0.6, -3.4, -0.2);
