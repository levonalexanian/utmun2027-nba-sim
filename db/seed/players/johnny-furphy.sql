-- https://www.nba.com/stats/player/1642277
-- https://www.basketball-reference.com/players/f/furphjo01.html
-- https://www.salaryswish.com/players/johnny-furphy

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'johnny-furphy', 1642277, 'Johnny Furphy', 'SG', NULL,
    80, 200, '2004-12-08', 'Australia', 'Kansas', 'Kansas',
    2024, 35, 2, '12', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2024, 50, 0, 379, 103, 71, 23, 48, 19, 18, 11, 12, 41,
        35, 92, 15, 50, 18, 22, 0.506, 0.462, 0.130, 9.8, 0.5, -2.5, 0),
    ('IND', 2025, 35, 21, 643, 180, 153, 32, 121, 41, 20, 7, 29, 65,
        70, 149, 23, 71, 17, 35, 0.547, 0.547, 0.128, 9.2, 0.5, -3.7, -0.3);
