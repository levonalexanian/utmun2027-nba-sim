-- https://www.nba.com/stats/player/202699
-- https://www.basketball-reference.com/players/h/harrito02.html
-- https://www.salaryswish.com/players/tobias-harris

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tobias-harris', 202699, 'Tobias Harris', 'PF', 'SF',
    80, 226, '1992-07-15', 'USA', 'Tennessee', 'Tennessee',
    2011, 19, 15, '12', 26634146
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 73, 73, 2543, 1257, 496, 77, 419, 252, 47, 43, 116, 164,
        493, 1022, 101, 275, 170, 202, 0.566, 0.532, 0.217, 15.9, 5.6, 0, 1.3),
    ('PHI', 2022, 74, 74, 2436, 1085, 424, 67, 357, 186, 68, 40, 89, 149,
        423, 845, 126, 324, 113, 129, 0.602, 0.575, 0.182, 14.8, 5.9, 0.7, 1.7),
    ('PHI', 2023, 70, 70, 2368, 1204, 453, 80, 373, 217, 70, 46, 93, 115,
        463, 951, 91, 258, 187, 213, 0.576, 0.535, 0.207, 16.5, 5.9, 0.9, 1.7),
    ('DET', 2024, 73, 73, 2305, 1002, 432, 65, 367, 162, 74, 57, 85, 138,
        384, 805, 91, 264, 143, 166, 0.571, 0.534, 0.176, 13.9, 5.2, 0.1, 1.2),
    ('DET', 2025, 63, 63, 1746, 836, 323, 55, 268, 157, 58, 26, 63, 107,
        309, 659, 82, 223, 136, 157, 0.574, 0.531, 0.188, 15, 5.3, 1.4, 1.5);
