-- https://www.basketball-reference.com/players/b/barlodo01.html
-- https://www.nba.com/stats/player/1631230
-- https://www.salaryswish.com/players/dominick-barlow
-- https://www.nba.com/player/1631230/bio

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dominick-barlow', 1631230, 'Dominick Barlow', 'PF', 'C',
    81, 224, '2003-05-26', 'USA', 'Team Overtime (Overtime Elite)',
    NULL, NULL, 4, '25', 3415000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2022, 28, 0, 408, 110, 102, 46, 56, 24, 10, 19, 15, 56,
        46, 86, 0, 4, 18, 25, 0.567, 0.535, 0.113, 12.4, 0.7, -4.6, -0.3),
    ('SAS', 2023, 33, 1, 420, 144, 113, 45, 68, 36, 12, 14, 9, 47,
        56, 113, 3, 9, 29, 42, 0.548, 0.509, 0.141, 14.6, 1.1, -1.7, 0.0),
    ('ATL', 2024, 35, 4, 375, 148, 85, 35, 50, 19, 9, 16, 5, 47,
        60, 113, 7, 27, 21, 33, 0.580, 0.562, 0.145, 14.6, 1.0, -2.2, 0.0),
    ('PHI', 2025, 71, 59, 1689, 545, 340, 133, 207, 87, 63, 53, 56, 150,
        215, 399, 21, 82, 94, 131, 0.597, 0.565, 0.128, 13.2, 3.9, -1.1, 0.4);
