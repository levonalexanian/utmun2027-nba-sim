-- https://www.nba.com/stats/player/1631106
-- https://www.basketball-reference.com/players/e/easonta01.html
-- https://www.salaryswish.com/players/tari-eason

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tari-eason', 1631106, 'Tari Eason', 'PF', NULL,
    80, 215, '2001-05-10', 'USA', 'Louisiana State', 'Louisiana State',
    2022, 17, 4, '17', 5675766
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2022, 82, 5, 1767, 760, 496, 195, 301, 88, 96, 47, 101, 189,
        296, 660, 59, 172, 109, 145, 0.525, 0.493, 0.193, 15.2, 2.6, -1.7, 0.1),
    ('HOU', 2023, 22, 0, 480, 215, 153, 46, 107, 27, 31, 19, 20, 51,
        88, 189, 18, 50, 21, 33, 0.528, 0.513, 0.198, 17.1, 1.3, 1.6, 0.4),
    ('HOU', 2024, 57, 16, 1420, 686, 362, 128, 234, 83, 97, 50, 65, 136,
        272, 559, 63, 184, 79, 104, 0.567, 0.543, 0.194, 18.5, 5, 3.6, 2),
    ('HOU', 2025, 60, 34, 1549, 627, 376, 124, 252, 90, 72, 28, 81, 138,
        241, 580, 93, 260, 52, 67, 0.514, 0.496, 0.187, 12.9, 2.9, -1.6, 0.2);
