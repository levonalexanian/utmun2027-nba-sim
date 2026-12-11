-- https://www.nba.com/stats/player/1642920
-- https://www.basketball-reference.com/players/s/sandeko01.html
-- https://www.salaryswish.com/players/kobe-sanders
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/kobe-sanders/1231938/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kobe-sanders', 1642920, 'Kobe Sanders', 'SG', 'SF',
    80, 207, '2002-05-30', 'USA', 'Nevada', 'Nevada',
    2025, 50, 1, '4', 829383
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2025, 68, 16, 1351, 495, 153, 29, 124, 109, 49, 10, 81, 146,
        179, 384, 80, 196, 57, 69, 0.597, 0.570, 0.163, 10, 1.4, -2.9, -0.3);
