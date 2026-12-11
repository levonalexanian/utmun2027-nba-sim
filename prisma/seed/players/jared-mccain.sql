-- https://www.nba.com/stats/player/1642272
-- https://www.basketball-reference.com/players/m/mccaija01.html
-- https://www.salaryswish.com/players/jared-mccain

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jared-mccain', 1642272, 'Jared McCain', 'SG', 'PG',
    75, 195, '2004-02-20', 'USA', 'Duke', 'Duke',
    2024, 16, 2, '3', 4121360
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2024, 23, 8, 592, 352, 56, 13, 43, 60, 15, 0, 37, 37,
        126, 274, 51, 133, 49, 56, 0.589, 0.553, 0.247, 15.2, 0.7, 0.2, 0.3),
    ('TOT', 2025, 67, 3, 1160, 558, 137, 23, 114, 90, 35, 5, 56, 81,
        204, 480, 99, 257, 51, 59, 0.551, 0.528, 0.207, 11.6, 1.5, -2.4, -0.1),
    ('PHI', 2025, 37, 1, 620, 245, 75, 6, 69, 62, 22, 2, 30, 43,
        89, 231, 45, 119, 22, 25, 0.506, 0.483, 0.185, 9.4, 0.3, -3.7, -0.3),
    ('OKC', 2025, 30, 2, 540, 313, 62, 17, 45, 28, 13, 3, 26, 38,
        115, 249, 54, 138, 29, 34, 0.593, 0.570, 0.232, 14.0, 1.1, -0.9, 0.1);
