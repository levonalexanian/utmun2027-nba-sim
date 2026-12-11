-- https://www.nba.com/stats/player/1630532?PerMode=Totals
-- https://www.basketball-reference.com/players/w/wagnefr01.html
-- https://www.salaryswish.com/players/franz-wagner

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'franz-wagner', 1630532, 'Franz Wagner', 'SF', NULL,
    82, 220, '2001-08-27', 'Germany', 'Michigan', 'Michigan',
    2021, 8, 5, '22', 38661750
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 79, 79, 2429, 1197, 356, 84, 272, 231, 68, 34, 119, 164,
        456, 975, 96, 271, 189, 219, 0.559, 0.517, 0.212, 14.7, 4.0, -0.7, 0.8),
    ('ORL', 2022, 80, 80, 2609, 1485, 329, 70, 259, 283, 77, 17, 167, 183,
        542, 1118, 130, 360, 271, 322, 0.589, 0.543, 0.235, 15.9, 5.4, -0.1, 1.3),
    ('ORL', 2023, 72, 72, 2337, 1421, 381, 72, 309, 269, 76, 28, 137, 168,
        528, 1096, 94, 334, 271, 319, 0.575, 0.525, 0.257, 17.6, 6.4, 1.2, 1.9),
    ('ORL', 2024, 60, 60, 2023, 1449, 342, 56, 286, 284, 75, 21, 138, 147,
        537, 1161, 104, 352, 271, 311, 0.558, 0.507, 0.310, 20.1, 5.6, 3.1, 2.6),
    ('ORL', 2025, 34, 32, 1019, 699, 177, 43, 134, 113, 32, 11, 58, 72,
        244, 507, 48, 139, 163, 198, 0.588, 0.529, 0.270, 19.2, 2.8, 2.5, 1.2);
