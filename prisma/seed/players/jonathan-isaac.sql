-- https://www.nba.com/stats/player/1628371?PerMode=Totals
-- https://www.basketball-reference.com/players/i/isaacjo01.html
-- https://www.salaryswish.com/players/jonathan-isaac

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jonathan-isaac', 1628371, 'Jonathan Isaac', 'PF', 'SF',
    82, 230, '1997-10-03', 'USA', 'Florida State', 'Florida State',
    2017, 6, 7, '1', 15000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2022, 11, 0, 124, 55, 44, 15, 29, 6, 14, 4, 4, 5,
        22, 53, 6, 15, 5, 9, 0.483, 0.472, 0.211, 20.3, 0.3, 4.0, 0.2),
    ('ORL', 2023, 58, 2, 915, 393, 260, 73, 187, 30, 43, 70, 27, 64,
        146, 286, 42, 112, 59, 82, 0.610, 0.584, 0.167, 19.2, 3.6, 3.8, 1.4),
    ('ORL', 2024, 71, 1, 1090, 380, 314, 120, 194, 40, 61, 80, 33, 90,
        134, 324, 39, 151, 73, 107, 0.512, 0.474, 0.162, 16.6, 3.4, 0.7, 0.7),
    ('ORL', 2025, 52, 0, 521, 134, 132, 43, 89, 22, 20, 31, 18, 41,
        46, 109, 7, 38, 35, 58, 0.498, 0.454, 0.124, 11.5, 0.9, -1.6, 0.1);
