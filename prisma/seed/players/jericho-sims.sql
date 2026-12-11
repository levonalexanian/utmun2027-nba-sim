-- https://www.nba.com/stats/player/1630579
-- https://www.basketball-reference.com/players/s/simsje01.html
-- https://www.salaryswish.com/players/jericho-sims

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jericho-sims', 1630579, 'Jericho Sims', 'C', 'PF',
    82, 250, '1998-10-20', 'USA', 'Texas', 'Texas',
    2021, 58, 5, '00', 2461463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 41, 5, 555, 90, 169, 61, 108, 21, 11, 22, 20, 66,
        39, 54, 0, 0, 12, 29, 0.674, 0.722, 0.069, 11.6, 1.5, -1.7, 0),
    ('NYK', 2022, 52, 16, 812, 178, 242, 99, 143, 25, 15, 28, 27, 96,
        83, 107, 0, 1, 12, 16, 0.780, 0.776, 0.074, 13.8, 2.6, -0.5, 0.3),
    ('NYK', 2023, 45, 11, 585, 92, 147, 56, 91, 25, 8, 19, 16, 45,
        38, 55, 0, 0, 16, 24, 0.702, 0.691, 0.060, 10.9, 1.5, -1.8, 0),
    ('TOT', 2024, 53, 5, 632, 98, 197, 71, 126, 33, 10, 19, 33, 65,
        45, 71, 0, 0, 8, 13, 0.639, 0.634, 0.076, 10, 1.3, -3, -0.2),
    ('NYK', 2024, 39, 5, 422, 64, 129, 51, 78, 22, 8, 10, 21, 46,
        28, 46, 0, 0, 8, 13, 0.619, 0.609, 0.075, 9.9, 0.8, -3.5, -0.2),
    ('MIL', 2024, 14, 0, 210, 34, 68, 20, 48, 11, 2, 9, 12, 19,
        17, 25, 0, 0, 0, 0, 0.680, 0.680, 0.077, 10.2, 0.4, -1.9, 0),
    ('MIL', 2025, 67, 19, 1318, 334, 370, 147, 223, 104, 19, 17, 75, 146,
        145, 185, 0, 0, 44, 71, 0.772, 0.784, 0.098, 12.9, 3.2, -3.1, -0.4);
