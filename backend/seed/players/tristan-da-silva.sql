-- https://www.nba.com/stats/player/1641783?PerMode=Totals
-- https://www.basketball-reference.com/players/d/dasiltr01.html
-- https://www.salaryswish.com/players/tristan-da-silva

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tristan-da-silva', 1641783, 'Tristan da Silva', 'SF', 'PF',
    80, 217, '2001-05-15', 'Germany', 'Colorado', 'Colorado',
    2024, 18, 2, '23', 3809520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2024, 74, 38, 1629, 533, 245, 73, 172, 113, 33, 18, 56, 94,
        199, 483, 80, 239, 55, 63, 0.522, 0.495, 0.152, 9.9, 2.5, -2.6, -0.3),
    ('ORL', 2025, 77, 34, 1899, 762, 284, 58, 226, 124, 68, 25, 69, 117,
        279, 620, 120, 321, 84, 95, 0.576, 0.547, 0.162, 12.0, 3.3, -0.6, 0.7);
