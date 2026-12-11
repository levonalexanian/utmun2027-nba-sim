-- https://www.nba.com/stats/player/1641710?PerMode=Totals
-- https://www.basketball-reference.com/players/b/blackan01.html
-- https://www.salaryswish.com/players/anthony-black

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'anthony-black', 1641710, 'Anthony Black', 'PG', 'SG',
    79, 200, '2004-01-20', 'USA', 'Arkansas', 'Arkansas',
    2023, 6, 3, '0', 7970280
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2023, 69, 33, 1164, 316, 139, 33, 106, 91, 35, 21, 56, 110,
        115, 247, 37, 94, 49, 80, 0.560, 0.540, 0.127, 8.4, 1.6, -3.0, -0.3),
    ('ORL', 2024, 78, 10, 1887, 736, 230, 52, 178, 240, 86, 48, 139, 166,
        262, 620, 62, 195, 150, 197, 0.521, 0.473, 0.196, 11.6, 2.4, -1.9, 0.0),
    ('ORL', 2025, 64, 40, 1910, 959, 244, 47, 197, 236, 91, 45, 132, 170,
        345, 772, 100, 300, 169, 231, 0.549, 0.512, 0.222, 13.7, 2.6, -0.6, 0.7);
