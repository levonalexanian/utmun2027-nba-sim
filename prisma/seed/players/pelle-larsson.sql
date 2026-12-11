-- https://www.nba.com/stats/player/1641796?PerMode=Totals
-- https://www.basketball-reference.com/players/l/larsspe01.html
-- https://www.salaryswish.com/players/pelle-larsson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pelle-larsson', 1641796, 'Pelle Larsson', 'SG', 'SF',
    77, 215, '2001-02-23', 'Sweden', 'Arizona', 'Arizona',
    2024, 44, 2, '9', 1955378
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2024, 55, 8, 782, 251, 92, 28, 64, 65, 32, 7, 24, 91,
        89, 203, 32, 95, 41, 61, 0.546, 0.517, 0.144, 10.2, 1.4, -3.1, -0.2),
    ('MIA', 2025, 70, 54, 1849, 800, 244, 69, 175, 236, 49, 16, 101, 148,
        277, 559, 62, 192, 184, 231, 0.605, 0.551, 0.168, 13.1, 4.1, -1.2, 0.4);
