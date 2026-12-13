-- https://www.nba.com/stats/player/1642859?PerMode=Totals
-- https://www.basketball-reference.com/players/r/richaja02.html
-- https://www.salaryswish.com/players/jase-richardson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jase-richardson', 1642859, 'Jase Richardson', 'SG', NULL,
    73, 180, '2005-10-16', 'USA', 'Michigan State', 'Michigan State',
    2025, 25, 1, '11', 2983320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2025, 54, 0, 587, 239, 63, 21, 42, 58, 19, 2, 25, 53,
        89, 188, 28, 79, 33, 46, 0.574, 0.548, 0.168, 11.5, 1.0, -2.5, -0.1);
