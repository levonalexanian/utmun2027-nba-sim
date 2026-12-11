-- https://www.nba.com/stats/player/1642276?PerMode=Totals
-- https://www.basketball-reference.com/players/w/wareke01.html
-- https://www.salaryswish.com/players/kelel-ware

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kelel-ware', 1642276, 'Kel''el Ware', 'C', NULL,
    84, 230, '2004-04-20', 'USA', 'Indiana', 'Indiana',
    2024, 15, 2, '7', 4293360
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2024, 64, 36, 1422, 595, 473, 116, 357, 60, 39, 71, 57, 111,
        257, 464, 35, 111, 46, 67, 0.603, 0.592, 0.172, 17.4, 4.1, -0.1, 0.7),
    ('MIA', 2025, 77, 34, 1704, 851, 694, 217, 477, 56, 59, 84, 62, 119,
        344, 649, 92, 233, 71, 96, 0.616, 0.601, 0.180, 20.0, 6.2, 2.1, 1.8);
