-- https://www.nba.com/stats/player/1642461
-- https://www.basketball-reference.com/players/j/jonessp01.html
-- https://www.salaryswish.com/players/spencer-jones

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'spencer-jones', 1642461, 'Spencer Jones', 'SF', 'PF',
    79, 225, '2001-06-14', 'USA', 'Stanford', 'Stanford',
    NULL, NULL, 2, '21', 1066545
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2024, 20, 0, 125, 26, 17, 8, 9, 5, 5, 5, 5, 17,
        11, 34, 1, 17, 3, 3, 0.368, 0.338, 0.137, 4.5, -0.1, -8.5, -0.2),
    ('DEN', 2025, 64, 37, 1417, 352, 209, 75, 134, 51, 52, 29, 31, 175,
        132, 262, 57, 144, 31, 51, 0.619, 0.613, 0.097, 9.3, 2.6, -2.4, -0.1);
