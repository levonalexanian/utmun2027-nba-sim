-- https://www.nba.com/stats/player/1642383
-- https://www.basketball-reference.com/players/c/claytwa01.html
-- https://www.salaryswish.com/players/walter-clayton-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'walter-clayton-jr', 1642383, 'Walter Clayton Jr.', 'PG', NULL,
    76, 195, '2003-03-06', 'USA', 'Florida', 'Florida',
    2025, 18, 1, '4', 3941320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2025, 69, 6, 1411, 538, 139, 25, 114, 279, 44, 19, 116, 119,
        177, 461, 75, 244, 109, 121, 0.523, 0.465, 0.185, 10.3, 0.3, -4.3, -0.8),
    ('MEM', 2025, 24, 6, 599, 232, 51, 10, 41, 136, 20, 7, 59, 41,
        75, 205, 31, 101, 51, 59, 0.502, 0.441, 0.201, 10.1, -0.1, -5.8, -0.6),
    ('UTA', 2025, 45, 0, 811, 306, 88, 15, 73, 143, 24, 12, 57, 78,
        102, 256, 44, 143, 58, 62, 0.540, 0.484, 0.172, 10.4, 0.3, -3.2, -0.2);
