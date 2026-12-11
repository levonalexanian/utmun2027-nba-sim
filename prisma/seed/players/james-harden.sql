-- https://www.nba.com/stats/player/201935
-- https://www.basketball-reference.com/players/h/hardeja01.html
-- https://www.salaryswish.com/players/james-harden

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'james-harden', 201935, 'James Harden', 'PG', NULL,
    77, 220, '1989-08-26', 'USA', 'Arizona State', 'Arizona State',
    2009, 3, 17, '1', 39182693
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 65, 65, 2419, 1432, 500, 55, 445, 667, 82, 36, 284, 153,
        407, 992, 148, 448, 470, 536, 0.583, 0.485, 0.272, 20.9, 7.6, 4, 3.7),
    ('BKN', 2021, 44, 44, 1627, 990, 351, 42, 309, 447, 56, 31, 212, 105,
        292, 706, 102, 307, 304, 350, 0.576, 0.486, 0.283, 20.4, 4.4, 4.1, 2.5),
    ('PHI', 2021, 21, 21, 792, 442, 149, 13, 136, 220, 26, 5, 72, 48,
        115, 286, 46, 141, 166, 186, 0.601, 0.483, 0.249, 21.8, 3.3, 3.8, 1.2),
    ('PHI', 2022, 58, 58, 2135, 1216, 354, 40, 314, 618, 71, 31, 195, 112,
        371, 842, 161, 418, 313, 361, 0.607, 0.536, 0.250, 21.6, 8.4, 5.4, 4),
    ('LAC', 2023, 72, 72, 2470, 1192, 369, 34, 335, 614, 77, 57, 185, 127,
        352, 822, 186, 488, 302, 344, 0.612, 0.541, 0.206, 18.6, 8.4, 4.1, 3.8),
    ('LAC', 2024, 79, 79, 2789, 1802, 456, 55, 401, 687, 118, 55, 341, 162,
        531, 1295, 235, 668, 505, 578, 0.582, 0.501, 0.296, 20, 8.3, 4.3, 4.4),
    ('TOT', 2025, 70, 70, 2438, 1652, 336, 40, 296, 557, 79, 28, 245, 137,
        487, 1123, 215, 573, 463, 524, 0.610, 0.529, 0.286, 20.7, 7.7, 3.9, 3.6),
    ('LAC', 2025, 44, 44, 1559, 1118, 212, 27, 185, 358, 57, 16, 162, 83,
        323, 771, 135, 389, 337, 374, 0.598, 0.506, 0.312, 21.7, 4.8, 3.8, 2.3),
    ('CLE', 2025, 26, 26, 879, 534, 124, 13, 111, 199, 22, 12, 83, 54,
        164, 352, 80, 184, 126, 150, 0.639, 0.580, 0.240, 18.9, 2.9, 4, 1.3);
