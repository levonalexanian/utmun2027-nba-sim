-- https://www.nba.com/stats/player/1631204
-- https://www.basketball-reference.com/players/s/sassema01.html
-- https://www.salaryswish.com/players/marcus-sasser

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'marcus-sasser', 1631204, 'Marcus Sasser', 'PG', NULL,
    73, 195, '2000-09-21', 'USA', 'Houston', 'Houston',
    2023, 25, 3, '25', 2886720
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2023, 71, 11, 1351, 586, 125, 11, 114, 236, 44, 12, 90, 103,
        219, 512, 90, 240, 58, 66, 0.542, 0.516, 0.199, 11.8, 0.9, -2.6, -0.2),
    ('DET', 2024, 57, 1, 811, 375, 69, 18, 51, 133, 37, 4, 54, 72,
        137, 296, 58, 152, 43, 51, 0.589, 0.561, 0.194, 14, 1.8, -0.6, 0.3),
    ('DET', 2025, 38, 5, 457, 197, 39, 7, 32, 75, 20, 4, 31, 41,
        69, 177, 44, 106, 15, 18, 0.533, 0.514, 0.196, 11.2, 0.8, -1.7, 0);
