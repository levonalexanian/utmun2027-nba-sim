-- https://www.nba.com/stats/player/1642285
-- https://www.basketball-reference.com/players/s/spencca01.html
-- https://www.salaryswish.com/players/cam-spencer
-- https://www.nba.com/stats/players/traditional?Season=2024-25&SeasonType=Regular%20Season&PerMode=Totals&TeamID=1610612763

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cam-spencer', 1642285, 'Cam Spencer', 'SG', NULL,
    75, 205, '2000-04-06', 'USA', 'Connecticut', 'Connecticut',
    2024, 53, 2, '24', 2537989
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2024, 25, 1, 252, 106, 30, 12, 18, 34, 9, 1, 6, 23,
        34, 82, 19, 52, 19, 19, 0.587, 0.530, 0.154, 14.2, 0.8, 0.5, 0.2),
    ('MEM', 2025, 72, 20, 1714, 798, 183, 40, 143, 400, 52, 11, 93, 103,
        263, 556, 146, 325, 126, 134, 0.649, 0.604, 0.172, 17.2, 5.3, 2.2, 1.8);
