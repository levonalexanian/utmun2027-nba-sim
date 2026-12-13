-- https://www.nba.com/stats/player/1631099
-- https://www.basketball-reference.com/players/m/murrake02.html
-- https://www.salaryswish.com/players/keegan-murray

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keegan-murray', 1631099, 'Keegan Murray', 'PF', NULL,
    80, 225, '2000-08-19', 'USA', 'Iowa', 'Iowa',
    2022, 4, 4, '13', 11144093
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2022, 80, 78, 2382, 976, 371, 89, 282, 98, 61, 42, 60, 162,
        354, 782, 206, 501, 62, 81, 0.597, 0.584, 0.158, 12.3, 4.3, -0.6, 0.8),
    ('SAC', 2023, 77, 77, 2588, 1172, 420, 106, 314, 129, 79, 59, 64, 205,
        443, 975, 183, 511, 103, 124, 0.569, 0.548, 0.181, 13.3, 5.2, -0.9, 0.8),
    ('SAC', 2024, 76, 76, 2610, 942, 507, 146, 361, 109, 61, 69, 60, 186,
        364, 820, 154, 449, 60, 72, 0.553, 0.538, 0.150, 12, 4.4, -1.6, 0.2),
    ('SAC', 2025, 23, 22, 793, 321, 132, 33, 99, 38, 24, 36, 27, 42,
        126, 300, 31, 112, 38, 49, 0.499, 0.472, 0.187, 11.7, 0.2, -3.1, -0.2);
