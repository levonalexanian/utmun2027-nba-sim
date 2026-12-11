-- https://www.basketball-reference.com/players/a/agbajoc01.html
-- https://www.nba.com/stats/player/1630534
-- https://www.salaryswish.com/players/ochai-agbaji

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ochai-agbaji', 1630534, 'Ochai Agbaji', 'SG', NULL,
    77, 215, '2000-04-20', 'USA', 'Kansas', 'Kansas',
    2022, 14, 4, '30', 6383525
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2022, 59, 22, 1209, 467, 121, 43, 78, 67, 16, 15, 41, 99,
        165, 386, 81, 228, 56, 69, 0.561, 0.532, 0.158, 9.5, 1.3, -3.0, -0.3),
    ('TOT', 2023, 78, 28, 1641, 455, 216, 74, 142, 83, 47, 44, 64, 117,
        178, 433, 62, 211, 37, 56, 0.497, 0.483, 0.134, 7.7, 0.1, -4.4, -1.0),
    ('UTA', 2023, 51, 10, 1003, 274, 126, 35, 91, 47, 27, 29, 34, 66,
        106, 249, 47, 142, 15, 20, 0.531, 0.520, 0.122, 8.1, 0.4, -3.0, -0.3),
    ('TOR', 2023, 27, 18, 638, 181, 90, 39, 51, 36, 20, 15, 30, 51,
        72, 184, 15, 69, 22, 36, 0.453, 0.432, 0.154, 7.1, -0.3, -6.5, -0.7),
    ('TOR', 2024, 64, 45, 1739, 667, 242, 61, 181, 98, 58, 30, 54, 125,
        266, 534, 101, 253, 34, 48, 0.601, 0.593, 0.146, 12.0, 3.1, -0.7, 0.5),
    ('TOT', 2025, 62, 13, 973, 314, 141, 46, 95, 47, 24, 17, 31, 93,
        122, 280, 34, 128, 36, 43, 0.525, 0.496, 0.146, 8.9, 0.9, -4.0, -0.5),
    ('TOR', 2025, 42, 13, 650, 181, 95, 33, 62, 30, 17, 11, 19, 75,
        72, 170, 12, 65, 25, 29, 0.495, 0.459, 0.133, 7.5, 0.6, -4.7, -0.5),
    ('BKN', 2025, 20, 0, 323, 133, 46, 13, 33, 17, 7, 6, 12, 18,
        50, 110, 22, 63, 11, 14, 0.572, 0.555, 0.173, 11.7, 0.3, -2.7, -0.1);
