-- https://www.nba.com/stats/player/1630311
-- https://www.basketball-reference.com/players/s/spencpa01.html
-- https://www.salaryswish.com/players/pat-spencer
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/pat-spencer/1176145/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pat-spencer', 1630311, 'Pat Spencer', 'PG', NULL,
    74, 205, '1996-07-04', 'USA', 'Northwestern', 'Santa Cruz Warriors',
    2020, NULL, 3, '61', 1211689
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2023, 6, 0, 26, 4, 4, 2, 2, 5, 0, 0, 1, 1,
        2, 4, 0, 2, 0, 0, 0.500, 0.500, 0.081, 9.4, 0, -6.4, 0),
    ('GSW', 2024, 39, 0, 250, 98, 46, 15, 31, 48, 14, 3, 18, 20,
        41, 101, 5, 22, 11, 15, 0.455, 0.431, 0.212, 12.6, 0.3, -1.6, 0),
    ('GSW', 2025, 66, 14, 1229, 476, 158, 51, 107, 232, 48, 5, 85, 75,
        186, 436, 60, 168, 44, 57, 0.516, 0.495, 0.189, 12.1, 1.4, -2.3, -0.1);
