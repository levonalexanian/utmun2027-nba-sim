-- https://www.nba.com/stats/player/1642851?PerMode=Totals
-- https://www.basketball-reference.com/players/k/knuepko01.html
-- https://www.salaryswish.com/players/kon-knueppel

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kon-knueppel', 1642851, 'Kon Knueppel', 'SF', 'SG',
    78, 215, '2005-08-03', 'USA', 'Duke', 'Duke',
    2025, 4, 1, '7', 10015680
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2025, 81, 80, 2551, 1498, 432, 97, 335, 274, 57, 19, 161, 169,
        515, 1084, 273, 642, 195, 226, 0.633, 0.601, 0.223, 17.1, 8.0, 2.8, 3.1);
