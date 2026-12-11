-- https://www.nba.com/stats/player/1642848?PerMode=Totals
-- https://www.basketball-reference.com/players/j/johnstr03.html
-- https://www.salaryswish.com/players/tre-johnson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tre-johnson', 1642848, 'Tre Johnson', 'SG', NULL,
    77, 190, '2006-03-07', 'USA', 'Texas', 'Texas',
    2025, 6, 1, '12', 8237640
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2025, 60, 42, 1443, 733, 170, 29, 141, 122, 33, 18, 93, 122,
        271, 647, 115, 321, 76, 87, 0.535, 0.508, 0.225, 10.6, -0.7, -5.0, -1.1);
