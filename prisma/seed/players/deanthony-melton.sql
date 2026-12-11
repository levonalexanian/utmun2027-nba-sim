-- https://www.nba.com/stats/player/1629001
-- https://www.basketball-reference.com/players/m/meltode01.html
-- https://www.salaryswish.com/players/deanthony-melton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deanthony-melton', 1629001, 'De''Anthony Melton', 'PG', NULL,
    74, 200, '1998-05-28', 'USA', 'Southern California', 'Southern California',
    2018, 46, 8, '8', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 73, 15, 1657, 791, 328, 64, 264, 194, 104, 39, 112, 128,
        281, 695, 139, 372, 90, 120, 0.529, 0.504, 0.213, 15.2, 3.7, 1.9, 1.6),
    ('PHI', 2022, 77, 58, 2150, 780, 312, 69, 243, 197, 126, 41, 102, 191,
        277, 651, 157, 403, 69, 87, 0.566, 0.546, 0.164, 12.7, 4.2, 0.9, 1.6),
    ('PHI', 2023, 38, 33, 1023, 421, 141, 28, 113, 114, 60, 16, 39, 84,
        139, 360, 77, 214, 66, 79, 0.533, 0.493, 0.183, 13.4, 2.1, 0.5, 0.7),
    ('GSW', 2024, 6, 2, 121, 62, 20, 6, 14, 17, 7, 2, 10, 18,
        22, 54, 13, 35, 5, 8, 0.539, 0.528, 0.235, 13.3, 0.2, -0.8, 0),
    ('GSW', 2025, 49, 24, 1125, 602, 158, 39, 119, 125, 77, 20, 91, 91,
        215, 528, 72, 245, 100, 121, 0.518, 0.475, 0.254, 13.4, 0.7, -2.5, -0.1);
