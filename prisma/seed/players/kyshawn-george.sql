-- https://www.nba.com/stats/player/1642273?PerMode=Totals
-- https://www.basketball-reference.com/players/g/georgky01.html
-- https://www.salaryswish.com/players/kyshawn-george

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyshawn-george', 1642273, 'Kyshawn George', 'SF', 'SG',
    80, 200, '2003-12-12', 'Switzerland', 'Miami', 'Miami',
    2024, 24, 2, '18', 2719530
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2024, 68, 38, 1802, 590, 285, 49, 236, 169, 68, 50, 97, 201,
        203, 546, 114, 354, 70, 93, 0.503, 0.476, 0.159, 8.8, 0.1, -4.1, -0.9),
    ('WAS', 2025, 48, 48, 1391, 710, 245, 43, 202, 214, 48, 43, 125, 169,
        253, 577, 99, 260, 105, 131, 0.559, 0.524, 0.228, 13.8, 0.6, -1.2, 0.3);
