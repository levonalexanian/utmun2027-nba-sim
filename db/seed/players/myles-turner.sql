-- https://www.nba.com/stats/player/1626167
-- https://www.basketball-reference.com/players/t/turnemy01.html
-- https://www.salaryswish.com/players/myles-turner

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'myles-turner', 1626167, 'Myles Turner', 'C', NULL,
    83, 250, '1996-03-24', 'USA', 'Texas', 'Texas',
    2015, 11, 11, '3', 25318251
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2021, 42, 42, 1235, 540, 297, 65, 232, 44, 28, 118, 54, 119,
        200, 393, 61, 183, 79, 105, 0.615, 0.587, 0.171, 17.4, 3.1, 1.4, 1.1),
    ('IND', 2022, 62, 62, 1825, 1113, 466, 88, 378, 89, 36, 140, 103, 215,
        402, 733, 93, 249, 216, 276, 0.651, 0.612, 0.220, 20, 5.4, 2.1, 1.9),
    ('IND', 2023, 77, 77, 2076, 1313, 533, 113, 420, 100, 39, 144, 109, 232,
        476, 909, 116, 324, 245, 317, 0.626, 0.587, 0.234, 19.3, 5.8, 0.9, 1.5),
    ('IND', 2024, 72, 72, 2174, 1120, 471, 90, 381, 111, 54, 144, 123, 183,
        390, 811, 156, 394, 184, 238, 0.612, 0.577, 0.207, 16.1, 4.7, 0.4, 1.3),
    ('MIL', 2025, 71, 71, 1912, 846, 378, 75, 303, 103, 50, 115, 83, 185,
        284, 646, 147, 384, 131, 177, 0.584, 0.553, 0.186, 14.2, 3, -0.9, 0.5);
