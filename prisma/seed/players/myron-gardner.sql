-- https://www.nba.com/stats/player/1642066?PerMode=Totals
-- https://www.basketball-reference.com/players/g/gardnmy01.html
-- https://www.salaryswish.com/players/myron-gardner
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/myron-gardner/1197462/
-- https://basketball.realgm.com/nba/draft/past_drafts/2023

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'myron-gardner', 1642066, 'Myron Gardner', 'SF', 'SG',
    77, 220, '2001-05-21', 'USA', 'Arkansas-Little Rock', 'Osceola Magic',
    2023, NULL, 1, '15', 784302
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2025, 45, 7, 411, 163, 122, 39, 83, 44, 20, 8, 17, 78,
        59, 123, 26, 64, 19, 26, 0.606, 0.585, 0.150, 15.2, 1.4, 0.9, 0.3);
