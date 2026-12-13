-- https://www.nba.com/stats/player/1642258?PerMode=Totals
-- https://www.basketball-reference.com/players/r/risacza01.html
-- https://www.salaryswish.com/players/zaccharie-risacher

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zaccharie-risacher', 1642258, 'Zaccharie Risacher', 'SF', NULL,
    80, 200, '2005-04-08', 'France', 'JL Bourg-en-Bresse',
    2024, 1, 2, '10', 13197720
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2024, 75, 73, 1843, 942, 268, 86, 182, 92, 52, 37, 92, 149,
        357, 779, 122, 344, 106, 149, 0.558, 0.537, 0.209, 12.2, 1.8, -3.5, -0.7),
    ('ATL', 2025, 67, 46, 1503, 641, 257, 71, 186, 76, 59, 36, 58, 147,
        244, 536, 95, 258, 58, 90, 0.557, 0.544, 0.176, 11.8, 2.3, -2.5, -0.2);
