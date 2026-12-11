-- https://www.nba.com/stats/player/1642443?PerMode=Totals
-- https://www.basketball-reference.com/players/y/youngja05.html
-- https://www.salaryswish.com/players/jahmir-young
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/jahmir-young/1176274/
-- https://basketball.realgm.com/nba/draft/past_drafts/2024

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jahmir-young', 1642443, 'Jahmir Young', 'PG', 'SG',
    72, 185, '2000-10-07', 'USA', 'Maryland', 'Grand Rapids Gold',
    2024, NULL, 2, '17', 656323
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2024, 6, 0, 30, 11, 3, 1, 2, 6, 0, 0, 1, 2,
        4, 5, 1, 2, 2, 2, 0.935, 0.900, 0.096, 16.8, 0.1, 0.5, 0.0),
    ('MIA', 2025, 14, 0, 58, 25, 4, 2, 2, 9, 1, 0, 3, 7,
        10, 25, 3, 9, 2, 2, 0.483, 0.460, 0.203, 8.5, 0.0, -6.7, -0.1);
