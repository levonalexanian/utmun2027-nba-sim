-- https://www.nba.com/stats/player/1630230
-- https://www.basketball-reference.com/players/m/marshna01.html
-- https://www.salaryswish.com/players/naji-marshall
-- https://www.nba.com/mavs/mavs-add-naji-marshall

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'naji-marshall', 1630230, 'Naji Marshall', 'SF', NULL,
    78, 220, '1998-01-24', 'USA', 'Xavier', 'Xavier',
    2020, NULL, 6, '13', 9000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 55, 4, 736, 313, 142, 38, 104, 62, 33, 8, 46, 69,
        109, 269, 21, 105, 74, 93, 0.505, 0.444, 0.208, 12.3, 0.8, -3.2, -0.2),
    ('NOP', 2022, 77, 21, 1792, 698, 279, 48, 231, 189, 54, 14, 97, 113,
        247, 571, 66, 218, 138, 175, 0.539, 0.490, 0.178, 11.4, 2.5, -1.9, 0.1),
    ('NOP', 2023, 66, 1, 1257, 466, 240, 53, 187, 128, 49, 12, 65, 91,
        170, 367, 58, 150, 68, 86, 0.576, 0.542, 0.163, 12.7, 2.6, -0.7, 0.4),
    ('DAL', 2024, 69, 31, 1919, 914, 328, 76, 252, 208, 70, 11, 112, 109,
        362, 712, 60, 218, 130, 160, 0.584, 0.551, 0.200, 15.1, 3.5, -0.8, 0.6),
    ('DAL', 2025, 74, 47, 2184, 1128, 348, 65, 283, 241, 82, 6, 119, 143,
        419, 821, 62, 213, 228, 300, 0.592, 0.548, 0.205, 15.4, 4.3, -0.6, 0.8);
