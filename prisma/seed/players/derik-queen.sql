-- https://www.nba.com/stats/player/1642852
-- https://www.basketball-reference.com/players/q/queende01.html
-- https://www.salaryswish.com/players/derik-queen

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'derik-queen', 1642852, 'Derik Queen', 'C', NULL,
    81, 250, '2004-12-27', 'USA', 'Maryland', 'Maryland',
    2025, 13, 1, '22', 5057960
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2025, 81, 48, 2023, 948, 572, 136, 436, 298, 84, 74, 190, 215,
        354, 748, 23, 88, 217, 273, 0.546, 0.489, 0.218, 15.9, 2.7, -0.8, 0.6);
