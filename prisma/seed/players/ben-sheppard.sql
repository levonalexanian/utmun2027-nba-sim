-- https://www.nba.com/stats/player/1641767
-- https://www.basketball-reference.com/players/s/sheppbe01.html
-- https://www.salaryswish.com/players/ben-sheppard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ben-sheppard', 1641767, 'Ben Sheppard', 'SG', NULL,
    78, 190, '2001-07-16', 'USA', 'Belmont', 'Belmont',
    2023, 26, 3, '26', 2790720
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2023, 57, 1, 814, 252, 89, 15, 74, 53, 33, 2, 15, 88,
        90, 229, 49, 156, 23, 26, 0.524, 0.500, 0.132, 8.1, 0.8, -3.4, -0.3),
    ('IND', 2024, 63, 9, 1230, 332, 177, 44, 133, 85, 38, 14, 22, 125,
        120, 287, 68, 199, 24, 27, 0.555, 0.537, 0.113, 9.2, 2.1, -2, 0),
    ('IND', 2025, 65, 20, 1390, 459, 195, 43, 152, 114, 39, 6, 41, 114,
        168, 387, 84, 232, 39, 51, 0.561, 0.543, 0.138, 9.7, 1.4, -3, -0.4);
