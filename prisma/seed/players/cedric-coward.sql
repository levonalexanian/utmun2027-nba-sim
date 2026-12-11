-- https://www.nba.com/stats/player/1642907
-- https://www.basketball-reference.com/players/c/cowarce01.html
-- https://www.salaryswish.com/players/cedric-coward

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cedric-coward', 1642907, 'Cedric Coward', 'SG', NULL,
    77, 206, '2003-09-11', 'USA', 'Washington State', 'Washington State',
    2025, 11, 1, '23', 5715120
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2025, 62, 47, 1598, 843, 364, 83, 281, 171, 40, 27, 105, 126,
        305, 648, 93, 275, 140, 166, 0.585, 0.542, 0.215, 15.3, 2.5, -0.2, 0.7);
