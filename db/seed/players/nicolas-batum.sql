-- https://www.nba.com/stats/player/201587
-- https://www.basketball-reference.com/players/b/batumni01.html
-- https://www.salaryswish.com/players/nicolas-batum

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nicolas-batum', 201587, 'Nicolas Batum', 'SF', 'PF',
    79, 230, '1988-12-14', 'France', 'Le Mans',
    2008, 25, 18, '33', 5601600
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 59, 54, 1462, 491, 254, 29, 225, 100, 58, 42, 40, 80,
        179, 387, 108, 270, 25, 38, 0.608, 0.602, 0.133, 13.5, 3.7, 2.3, 1.6),
    ('LAC', 2022, 78, 19, 1709, 478, 299, 62, 237, 121, 54, 44, 50, 149,
        160, 381, 124, 317, 34, 48, 0.594, 0.583, 0.115, 11, 3.6, 0.5, 1),
    ('TOT', 2023, 60, 38, 1529, 320, 248, 70, 178, 128, 48, 38, 40, 109,
        116, 256, 73, 185, 15, 21, 0.603, 0.596, 0.086, 10.2, 3.3, -0.4, 0.6),
    ('LAC', 2023, 3, 0, 54, 8, 7, 0, 7, 5, 3, 4, 1, 5,
        3, 8, 2, 7, 0, 0, 0.500, 0.500, 0.073, 9.8, 0.1, 2.8, 0.1),
    ('PHI', 2023, 57, 38, 1475, 312, 241, 70, 171, 123, 45, 34, 39, 104,
        113, 248, 71, 178, 15, 21, 0.606, 0.599, 0.087, 10.3, 3.2, -0.5, 0.5),
    ('LAC', 2024, 78, 8, 1367, 313, 218, 47, 171, 84, 52, 36, 34, 111,
        104, 238, 88, 203, 17, 21, 0.633, 0.622, 0.090, 10.3, 3.5, 0.8, 1),
    ('LAC', 2025, 74, 6, 1295, 293, 184, 23, 161, 64, 47, 23, 37, 100,
        96, 238, 92, 228, 9, 11, 0.603, 0.597, 0.096, 8.4, 1.8, -1, 0.3);
