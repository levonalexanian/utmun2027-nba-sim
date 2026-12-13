-- https://www.nba.com/stats/player/1641747
-- https://www.basketball-reference.com/players/h/holmeda01.html
-- https://www.salaryswish.com/players/daron-holmes

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'daron-holmes-ii', 1641747, 'DaRon Holmes II', 'PF', NULL,
    81, 225, '2002-08-15', 'USA', 'Dayton', 'Dayton',
    2024, 22, 1, '14', 3168760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2025, 25, 6, 210, 93, 35, 8, 27, 16, 1, 6, 12, 19,
        31, 61, 20, 45, 11, 14, 0.692, 0.672, 0.164, 13.4, 0.4, -0.5, 0.1);
