-- https://www.nba.com/stats/player/1641715?PerMode=Totals
-- https://www.basketball-reference.com/players/w/whitmca01.html
-- https://www.salaryswish.com/players/cam-whitmore

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cam-whitmore', 1641715, 'Cam Whitmore', 'SF', NULL,
    78, 230, '2004-07-08', 'USA', 'Villanova', 'Villanova',
    2023, 20, 3, '1', 3539760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2023, 47, 2, 880, 579, 180, 44, 136, 33, 30, 17, 46, 64,
        212, 467, 79, 220, 76, 112, 0.561, 0.539, 0.271, 16.6, 1.5, 0.1, 0.5),
    ('HOU', 2024, 51, 3, 827, 477, 151, 36, 115, 49, 31, 13, 46, 44,
        179, 403, 65, 183, 54, 72, 0.549, 0.525, 0.239, 15.5, 1.8, 0.3, 0.5),
    ('WAS', 2025, 21, 0, 354, 193, 58, 19, 39, 15, 15, 8, 18, 25,
        77, 169, 16, 56, 23, 31, 0.528, 0.503, 0.237, 13.7, 0.0, -3.3, -0.1);
