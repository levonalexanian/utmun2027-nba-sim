-- https://www.nba.com/stats/player/1642364?PerMode=Totals
-- https://www.basketball-reference.com/players/w/watkija01.html
-- https://www.salaryswish.com/players/jamir-watkins
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/jamir-watkins/1232056/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamir-watkins', 1642364, 'Jamir Watkins', 'SG', 'SF',
    78, 210, '2001-07-06', 'USA', 'Florida State', 'Florida State',
    2025, 43, 1, '5', 1546981
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2025, 50, 7, 1032, 368, 194, 49, 145, 67, 54, 25, 40, 129,
        132, 296, 47, 158, 57, 82, 0.554, 0.525, 0.151, 11.8, 1.1, -3.3, -0.3);
