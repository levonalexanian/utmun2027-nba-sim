-- https://www.nba.com/stats/player/201949
-- https://www.basketball-reference.com/players/j/johnsja01.html
-- https://www.salaryswish.com/players/james-johnson
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'james-johnson', 201949, 'James Johnson', 'PF', NULL,
    79, 240, '1987-02-20', 'USA', 'Wake Forest', NULL,
    2009, 16, 16, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 62, 10, 1191, 340, 215, 51, 164, 130, 30, 34, 48, 162,
        144, 307, 23, 85, 29, 55, 0.5133, 0.5065, 0.137, 10.3, 1.7, -2.2, -0.1),
    ('IND', 2022, 18, 1, 162, 51, 30, 4, 26, 15, 7, 6, 8, 32,
        22, 49, 3, 15, 4, 8, 0.4855, 0.4796, 0.157, 8.4, 0.1, -4.4, -0.1),
    ('IND', 2023, 9, 0, 47, 8, 4, 1, 3, 8, 5, 1, 5, 9,
        3, 10, 0, 2, 2, 2, 0.3676, 0.3000, 0.142, 5, 0, -5.8, 0),
    ('IND', 2024, 12, 0, 37, 8, 6, 0, 6, 4, 0, 2, 4, 5,
        4, 11, 0, 3, 0, 1, 0.3497, 0.3636, 0.18, 0, -0.1, -9.7, -0.1);
