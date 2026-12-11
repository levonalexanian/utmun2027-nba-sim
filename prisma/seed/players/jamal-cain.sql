-- https://www.nba.com/stats/player/1631288?PerMode=Totals
-- https://www.basketball-reference.com/players/c/cainja01.html
-- https://www.salaryswish.com/players/jamal-cain
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/jamal-cain/1060409/
-- https://basketball.realgm.com/nba/draft/past_drafts/2022

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamal-cain', 1631288, 'Jamal Cain', 'SF', NULL,
    79, 191, '1999-03-20', 'USA', 'Oakland', 'Oakland',
    2022, NULL, 4, '8', 813908
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2022, 18, 0, 240, 98, 52, 15, 37, 12, 11, 1, 6, 21,
        37, 66, 7, 20, 17, 22, 0.647, 0.614, 0.151, 16.5, 0.8, 0.8, 0.2),
    ('MIA', 2023, 26, 1, 259, 97, 37, 15, 22, 10, 10, 5, 8, 22,
        34, 79, 11, 31, 18, 23, 0.544, 0.500, 0.167, 11.5, 0.5, -2.3, 0.0),
    ('NOP', 2024, 37, 0, 502, 196, 85, 27, 58, 22, 23, 9, 22, 46,
        68, 158, 26, 80, 34, 50, 0.544, 0.513, 0.170, 11.4, 0.4, -3.4, -0.2),
    ('ORL', 2025, 40, 1, 486, 215, 78, 28, 50, 29, 11, 4, 19, 53,
        74, 152, 28, 73, 39, 46, 0.624, 0.579, 0.166, 13.0, 1.2, -1.4, 0.1);
