-- https://www.nba.com/stats/player/1642275?PerMode=Totals
-- https://www.basketball-reference.com/players/s/salauti01.html
-- https://www.salaryswish.com/players/tidjane-salaun

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tidjane-salaun', 1642275, 'Tidjane Salaün', 'PF', 'SF',
    82, 207, '2005-08-10', 'France', 'Cholet Basket',
    2024, 6, 2, '31', 7738240
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2024, 60, 10, 1244, 353, 280, 70, 210, 74, 29, 14, 58, 84,
        114, 345, 58, 205, 67, 94, 0.457, 0.414, 0.152, 7.7, 0.0, -5.2, -1.0),
    ('CHA', 2025, 37, 0, 575, 222, 149, 26, 123, 27, 16, 7, 26, 54,
        80, 159, 36, 83, 26, 40, 0.629, 0.616, 0.149, 12.9, 1.4, -0.8, 0.2);
