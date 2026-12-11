-- https://www.nba.com/stats/player/1642267?PerMode=Totals
-- https://www.basketball-reference.com/players/c/carrica01.html
-- https://www.salaryswish.com/players/carlton-carrington

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bub-carrington', 1642267, 'Bub Carrington', 'PG', 'SG',
    76, 190, '2005-07-21', 'USA', 'Pittsburgh', 'Pittsburgh',
    2024, 14, 2, '7', 4287800
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2024, 82, 57, 2458, 807, 341, 33, 308, 364, 54, 21, 141, 190,
        300, 748, 138, 407, 69, 85, 0.514, 0.493, 0.158, 9.0, 0.2, -4.6, -1.6),
    ('WAS', 2025, 82, 48, 2271, 878, 276, 33, 243, 381, 52, 17, 191, 184,
        314, 741, 169, 414, 81, 111, 0.556, 0.538, 0.180, 9.9, -0.4, -4.7, -1.6);
