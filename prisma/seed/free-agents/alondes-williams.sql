-- https://www.nba.com/stats/player/1631214
-- https://www.basketball-reference.com/players/w/willial06.html
-- https://www.salaryswish.com/players/alondes-williams
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'alondes-williams', 1631214, 'Alondes Williams', 'SG', NULL,
    76, 210, '1999-06-19', 'USA', 'Triton College, Oklahoma, Wake Forest', NULL,
    NULL, NULL, 4, 136717
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2022, 1, 0, 5, 0, 1, 0, 1, 0, 0, 0, 2, 1,
        0, 0, 0, 0, 0, 0, NULL, NULL, 0.177, -20.9, -0.1, -26.5, 0),
    ('MIA', 2023, 7, 0, 16, 5, 1, 0, 1, 0, 0, 1, 2, 2,
        2, 8, 0, 4, 1, 1, 0.2962, 0.2500, 0.291, -7.9, -0.1, -23.2, -0.1),
    ('DET', 2024, 1, 0, 4, 5, 0, 0, 0, 1, 0, 0, 0, 0,
        2, 2, 1, 1, 0, 0, 1.2500, 1.2500, 0.211, 53.4, 0, 44.1, 0),
    ('WAS', 2025, 4, 0, 101, 44, 25, 5, 20, 12, 3, 3, 5, 4,
        16, 26, 5, 14, 7, 8, 0.7453, 0.7115, 0.143, 19.1, 0.3, 1.1, 0.1);
