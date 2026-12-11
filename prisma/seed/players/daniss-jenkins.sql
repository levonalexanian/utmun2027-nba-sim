-- https://www.nba.com/stats/player/1642450
-- https://www.basketball-reference.com/players/j/jenkida01.html
-- https://www.salaryswish.com/players/daniss-jenkins
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/daniss-jenkins/1182387/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'daniss-jenkins', 1642450, 'Daniss Jenkins', 'PG', NULL,
    76, 165, '2001-08-17', 'USA', 'St. John''s', 'St. John''s',
    NULL, NULL, 2, '24', 4169843
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2024, 7, 0, 23, 7, 2, 0, 2, 3, 0, 0, 1, 2,
        3, 10, 1, 7, 0, 2, 0.322, 0.350, 0.218, -0.1, -0.1, -15.8, -0.1),
    ('DET', 2025, 72, 19, 1455, 671, 166, 51, 115, 278, 64, 15, 115, 107,
        232, 568, 73, 195, 134, 161, 0.525, 0.473, 0.215, 13.4, 2.9, -0.7, 0.5);
