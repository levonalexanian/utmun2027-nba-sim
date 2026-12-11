-- https://www.nba.com/stats/player/1626156?PerMode=Totals
-- https://www.basketball-reference.com/players/r/russeda01.html
-- https://www.salaryswish.com/players/dangelo-russell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dangelo-russell', 1626156, 'D''Angelo Russell', 'PG', NULL,
    75, 193, '1996-02-23', 'USA', 'Ohio State', 'Ohio State',
    2015, 2, 11, NULL, 5685000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 65, 65, 2077, 1176, 216, 25, 191, 460, 62, 22, 165, 130,
        401, 975, 176, 518, 198, 240, 0.544, 0.502, 0.251, 16.3, 4.4, 0.8, 1.4),
    ('TOT', 2022, 71, 71, 2304, 1263, 215, 35, 180, 437, 70, 29, 186, 140,
        445, 948, 194, 490, 179, 216, 0.605, 0.572, 0.227, 16.3, 5.1, 1.5, 2.0),
    ('MIN', 2022, 54, 54, 1778, 967, 165, 28, 137, 334, 60, 21, 147, 117,
        338, 727, 148, 379, 143, 167, 0.604, 0.567, 0.228, 16.1, 3.8, 1.2, 1.4),
    ('LAL', 2022, 17, 17, 526, 296, 50, 7, 43, 103, 10, 8, 39, 23,
        107, 221, 46, 111, 36, 49, 0.610, 0.588, 0.226, 17.1, 1.3, 2.4, 0.6),
    ('LAL', 2023, 76, 69, 2484, 1369, 236, 28, 208, 482, 69, 36, 156, 156,
        492, 1080, 226, 545, 159, 192, 0.588, 0.560, 0.230, 16.0, 5.1, 0.9, 1.8),
    ('TOT', 2024, 58, 36, 1480, 732, 162, 20, 142, 297, 56, 23, 108, 115,
        249, 638, 113, 360, 121, 145, 0.522, 0.479, 0.240, 14.0, 1.9, -0.4, 0.6),
    ('LAL', 2024, 29, 10, 763, 359, 80, 8, 72, 136, 23, 4, 50, 53,
        129, 311, 56, 168, 45, 53, 0.537, 0.505, 0.221, 13.0, 1.0, -1.7, 0.1),
    ('BKN', 2024, 29, 26, 717, 373, 82, 12, 70, 161, 33, 19, 58, 62,
        120, 327, 57, 192, 76, 92, 0.508, 0.454, 0.259, 15.1, 0.9, 1.0, 0.5),
    ('DAL', 2025, 26, 3, 495, 264, 61, 8, 53, 104, 12, 2, 49, 30,
        94, 232, 33, 112, 43, 60, 0.511, 0.476, 0.260, 12.3, 0.0, -2.3, 0.0);
