-- https://www.nba.com/stats/player/1642857?PerMode=Totals
-- https://www.basketball-reference.com/players/j/jakucka01.html
-- https://www.salaryswish.com/players/kasparas-jakucionis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kasparas-jakucionis', 1642857, 'Kasparas Jakučionis', 'PG', 'SG',
    77, 200, '2006-05-29', 'Lithuania', 'Illinois-Urbana-Champaign', 'Illinois-Urbana-Champaign',
    2025, 20, 1, '25', 3508800
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2025, 53, 12, 945, 328, 138, 43, 95, 137, 33, 7, 50, 99,
        102, 238, 66, 156, 58, 66, 0.614, 0.567, 0.137, 11.9, 2.3, -0.4, 0.4);
