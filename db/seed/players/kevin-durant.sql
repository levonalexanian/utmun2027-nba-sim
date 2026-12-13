-- https://www.nba.com/stats/player/201142
-- https://www.basketball-reference.com/players/d/duranke01.html
-- https://www.salaryswish.com/players/kevin-durant

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kevin-durant', 201142, 'Kevin Durant', 'SF', 'PF',
    83, 240, '1988-09-29', 'USA', 'Texas', 'Texas',
    2007, 2, 18, '7', 53282609
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 55, 55, 2047, 1643, 407, 29, 378, 351, 48, 52, 191, 113,
        578, 1115, 115, 300, 372, 409, 0.634, 0.570, 0.312, 25.6, 8.4, 7.2, 4.8),
    ('TOT', 2022, 47, 47, 1672, 1366, 313, 17, 296, 235, 34, 67, 156, 99,
        483, 862, 93, 230, 307, 334, 0.677, 0.614, 0.307, 25.9, 6.8, 7.1, 3.9),
    ('BKN', 2022, 39, 39, 1403, 1158, 262, 14, 248, 207, 32, 57, 136, 92,
        410, 734, 71, 189, 267, 286, 0.673, 0.607, 0.315, 26.2, 5.7, 7, 3.2),
    ('PHX', 2022, 8, 8, 269, 208, 51, 3, 48, 28, 2, 10, 20, 7,
        73, 128, 22, 41, 40, 48, 0.697, 0.656, 0.268, 24.3, 1.1, 8, 0.7),
    ('PHX', 2023, 75, 75, 2791, 2032, 495, 41, 454, 378, 69, 91, 244, 133,
        751, 1436, 168, 407, 362, 423, 0.626, 0.581, 0.290, 21.2, 8.3, 4, 4.3),
    ('PHX', 2024, 62, 62, 2265, 1647, 374, 23, 351, 263, 50, 77, 190, 104,
        592, 1124, 160, 372, 303, 361, 0.642, 0.598, 0.287, 21.2, 5.2, 3.2, 3),
    ('HOU', 2025, 78, 78, 2840, 2026, 426, 41, 385, 372, 62, 71, 246, 142,
        716, 1376, 186, 450, 408, 467, 0.641, 0.588, 0.271, 21.1, 10.7, 4.5, 4.7);
