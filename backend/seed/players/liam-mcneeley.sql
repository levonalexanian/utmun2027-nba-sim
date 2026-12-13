-- https://www.nba.com/stats/player/1642862?PerMode=Totals
-- https://www.basketball-reference.com/players/m/mcneeli01.html
-- https://www.salaryswish.com/players/liam-mcneeley

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'liam-mcneeley', 1642862, 'Liam McNeeley', 'SF', 'PF',
    79, 210, '2005-10-10', 'USA', 'Connecticut', 'Connecticut',
    2025, 29, 1, '33', 2763960
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2025, 31, 0, 368, 132, 73, 13, 60, 24, 5, 3, 13, 36,
        38, 95, 24, 60, 32, 39, 0.588, 0.526, 0.144, 10.6, 0.9, -1.3, 0.1);
