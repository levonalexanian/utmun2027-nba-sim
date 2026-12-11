-- https://www.nba.com/stats/player/202685
-- https://www.basketball-reference.com/players/v/valanjo01.html
-- https://www.salaryswish.com/players/jonas-valanciunas

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jonas-valanciunas', 202685, 'Jonas Valančiūnas', 'C', NULL,
    83, 265, '1992-05-06', 'Lithuania', 'Lietuvos rytas Vilnius',
    2011, 5, 14, '17', 10395000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 74, 74, 2240, 1314, 843, 226, 617, 190, 41, 60, 179, 247,
        510, 938, 57, 158, 237, 289, 0.617, 0.574, 0.238, 21.2, 7.3, 1.9, 2.2),
    ('NOP', 2022, 79, 79, 1968, 1115, 804, 225, 579, 140, 20, 52, 159, 245,
        446, 816, 38, 109, 185, 224, 0.610, 0.570, 0.234, 19.3, 5.8, -0.4, 0.8),
    ('NOP', 2023, 82, 82, 1925, 1002, 721, 186, 535, 173, 32, 68, 111, 218,
        402, 719, 37, 120, 161, 205, 0.619, 0.585, 0.208, 19.8, 7.1, 1.2, 1.6),
    ('TOT', 2024, 81, 21, 1524, 843, 627, 190, 437, 164, 37, 46, 120, 181,
        345, 627, 8, 37, 145, 165, 0.602, 0.557, 0.228, 20.8, 4.3, 0.6, 1.0),
    ('WAS', 2024, 49, 12, 982, 564, 404, 120, 284, 108, 22, 28, 88, 97,
        231, 422, 7, 27, 95, 106, 0.602, 0.556, 0.238, 20.6, 2.3, 0.4, 0.6),
    ('SAC', 2024, 32, 9, 541, 279, 223, 70, 153, 56, 15, 18, 32, 84,
        114, 205, 1, 10, 50, 59, 0.604, 0.559, 0.209, 21.1, 2.1, 1.1, 0.4),
    ('DEN', 2025, 65, 6, 871, 567, 329, 105, 224, 78, 14, 37, 73, 133,
        227, 390, 8, 26, 105, 136, 0.630, 0.592, 0.261, 22.0, 2.9, 0.0, 0.4);
