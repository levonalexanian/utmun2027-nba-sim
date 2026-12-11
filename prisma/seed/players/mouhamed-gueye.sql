-- https://www.nba.com/stats/player/1631243?PerMode=Totals
-- https://www.basketball-reference.com/players/g/gueyemo02.html
-- https://www.salaryswish.com/players/mouhamed-gueye

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mouhamed-gueye', 1631243, 'Mouhamed Gueye', 'PF', NULL,
    83, 210, '2002-11-09', 'Senegal', 'Washington State', 'Washington State',
    2023, 39, 3, '18', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2023, 6, 0, 73, 24, 22, 10, 12, 4, 5, 4, 1, 13,
        8, 23, 3, 9, 5, 6, 0.468, 0.413, 0.152, 15.0, 0.2, -1.5, 0.0),
    ('ATL', 2024, 33, 28, 533, 197, 139, 44, 95, 27, 28, 33, 15, 55,
        72, 171, 21, 81, 32, 42, 0.520, 0.482, 0.157, 14.4, 1.2, -0.6, 0.2),
    ('ATL', 2025, 77, 8, 1179, 342, 275, 89, 186, 69, 61, 39, 33, 127,
        131, 290, 40, 130, 40, 62, 0.539, 0.521, 0.124, 12.0, 2.7, -1.3, 0.2);
