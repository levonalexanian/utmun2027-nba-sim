-- https://www.nba.com/stats/player/1631101
-- https://www.basketball-reference.com/players/s/sharpsh01.html
-- https://www.salaryswish.com/players/shaedon-sharpe

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'shaedon-sharpe', 1631101, 'Shaedon Sharpe', 'SG', NULL,
    77, 210, '2003-05-30', 'Canada', NULL, 'Dream City Christian Academy',
    2022, 7, 4, '17', 8399983
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2022, 80, 15, 1779, 789, 236, 63, 173, 94, 38, 24, 83, 136,
        306, 648, 102, 283, 75, 105, 0.568, 0.551, 0.190, 11.5, 1.2, -3.3, -0.6),
    ('POR', 2023, 32, 25, 1059, 510, 160, 42, 118, 94, 28, 12, 72, 88,
        176, 434, 60, 180, 98, 119, 0.524, 0.475, 0.224, 11.4, 0.5, -2.8, -0.2),
    ('POR', 2024, 72, 52, 2252, 1335, 324, 68, 256, 198, 62, 16, 150, 120,
        499, 1104, 147, 472, 190, 242, 0.551, 0.519, 0.251, 14.5, 3.0, -1.3, 0.4),
    ('POR', 2025, 50, 42, 1471, 1042, 217, 51, 166, 132, 70, 6, 147, 98,
        392, 868, 103, 306, 155, 197, 0.546, 0.511, 0.305, 15.3, 1.3, -1.4, 0.2);
