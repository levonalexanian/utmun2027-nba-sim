-- https://www.nba.com/stats/player/1642270
-- https://www.basketball-reference.com/players/c/clingdo01.html
-- https://www.salaryswish.com/players/donovan-clingan

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'donovan-clingan', 1642270, 'Donovan Clingan', 'C', NULL,
    86, 280, '2004-02-23', 'USA', 'Connecticut', 'Connecticut',
    2024, 7, 2, '23', 7128400
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2024, 67, 37, 1324, 436, 527, 217, 310, 77, 34, 110, 72, 189,
        180, 334, 14, 49, 62, 104, 0.574, 0.560, 0.142, 17.4, 4.0, -0.3, 0.6),
    ('POR', 2025, 77, 77, 2094, 934, 892, 347, 545, 162, 44, 130, 95, 182,
        356, 684, 84, 246, 138, 203, 0.604, 0.582, 0.169, 20.9, 8.6, 3.0, 2.6);
