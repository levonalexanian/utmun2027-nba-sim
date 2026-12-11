-- https://www.basketball-reference.com/players/s/sochaje01.html
-- https://www.nba.com/stats/player/1631110
-- https://www.salaryswish.com/players/jeremy-sochan

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jeremy-sochan', 1631110, 'Jeremy Sochan', 'PF', 'PG',
    80, 230, '2003-05-20', 'Poland', 'Baylor', 'Baylor',
    2022, 9, 4, '20', 7902859
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2022, 56, 53, 1458, 614, 295, 95, 200, 142, 43, 23, 97, 138,
        250, 552, 33, 134, 81, 116, 0.509, 0.483, 0.198, 11.4, 0.2, -4.0, -0.7),
    ('SAS', 2023, 74, 73, 2193, 861, 476, 137, 339, 249, 62, 40, 140, 168,
        340, 776, 70, 227, 111, 144, 0.513, 0.483, 0.188, 11.4, 1.4, -3.4, -0.8),
    ('SAS', 2024, 54, 23, 1364, 617, 352, 127, 225, 128, 45, 27, 84, 131,
        251, 469, 28, 91, 87, 125, 0.589, 0.565, 0.190, 15.9, 2.7, -1.2, 0.3),
    ('TOT', 2025, 44, 0, 469, 158, 107, 37, 70, 40, 17, 7, 21, 62,
        64, 129, 11, 45, 19, 26, 0.563, 0.539, 0.146, 12.2, 1.2, -1.2, 0.1),
    ('SAS', 2025, 28, 0, 358, 114, 73, 26, 47, 28, 10, 5, 18, 50,
        47, 99, 9, 35, 11, 16, 0.538, 0.520, 0.146, 9.7, 0.6, -3.0, -0.1),
    ('NYK', 2025, 16, 0, 111, 44, 34, 11, 23, 12, 7, 2, 3, 12,
        17, 30, 2, 10, 8, 10, 0.640, 0.600, 0.144, 20.2, 0.6, 4.8, 0.2);
