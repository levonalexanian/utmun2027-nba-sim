-- https://www.nba.com/stats/player/1642869?PerMode=Totals
-- https://www.basketball-reference.com/players/p/pendano01.html
-- https://www.salaryswish.com/players/noah-penda

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'noah-penda', 1642869, 'Noah Penda', 'SF', 'PF',
    79, 215, '2005-01-07', 'France', 'Le Mans Sarthe Basket',
    2025, 32, 1, '93', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2025, 59, 2, 757, 227, 187, 67, 120, 70, 30, 18, 42, 70,
        82, 203, 30, 93, 33, 48, 0.506, 0.478, 0.148, 11.3, 1.1, -1.5, 0.1);
