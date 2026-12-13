-- https://www.basketball-reference.com/players/b/battlja01.html
-- https://www.nba.com/stats/player/1642419
-- https://www.salaryswish.com/players/jamison-battle

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamison-battle', 1642419, 'Jamison Battle', 'SF', NULL,
    79, 220, '2001-05-10', 'USA', 'Ohio State', 'Ohio State',
    NULL, NULL, 2, '77', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2024, 59, 10, 1042, 419, 158, 37, 121, 53, 17, 10, 27, 92,
        149, 347, 105, 259, 16, 18, 0.590, 0.581, 0.153, 10.7, 1.7, -2.3, -0.1),
    ('TOR', 2025, 61, 2, 517, 192, 89, 20, 69, 24, 7, 3, 19, 42,
        74, 145, 35, 85, 9, 14, 0.635, 0.631, 0.141, 10.6, 0.9, -2.6, -0.1);
