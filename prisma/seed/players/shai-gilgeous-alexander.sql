-- https://www.nba.com/stats/player/1628983
-- https://www.basketball-reference.com/players/g/gilgesh01.html
-- https://www.salaryswish.com/players/shai-gilgeousalexander

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'shai-gilgeous-alexander', 1628983, 'Shai Gilgeous-Alexander', 'PG', 'SG',
    78, 195, '1998-07-12', 'Canada', 'Kentucky', 'Kentucky',
    2018, 11, 8, '2', 38333050
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 56, 56, 1942, 1371, 278, 37, 241, 331, 71, 46, 154, 142,
        477, 1052, 89, 297, 328, 405, 0.557, 0.496, 0.308, 20.9, 4.6, 3.4, 2.7),
    ('OKC', 2022, 68, 68, 2416, 2135, 329, 59, 270, 371, 112, 65, 192, 192,
        704, 1381, 58, 168, 669, 739, 0.626, 0.531, 0.328, 27.2, 11.4, 7.3, 5.6),
    ('OKC', 2023, 75, 75, 2553, 2254, 415, 65, 350, 465, 150, 67, 162, 184,
        796, 1487, 95, 269, 567, 649, 0.636, 0.567, 0.328, 29.3, 14.6, 9.0, 7.1),
    ('OKC', 2024, 76, 76, 2598, 2484, 379, 67, 312, 486, 131, 77, 183, 164,
        860, 1656, 163, 435, 601, 669, 0.637, 0.569, 0.348, 30.7, 16.7, 11.5, 8.9),
    ('OKC', 2025, 68, 68, 2259, 2117, 292, 38, 254, 448, 95, 52, 151, 139,
        731, 1321, 115, 298, 540, 614, 0.665, 0.597, 0.334, 30.8, 15.2, 11.7, 7.8);
