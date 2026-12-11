-- https://www.nba.com/stats/player/201569
-- https://www.basketball-reference.com/players/g/gordoer01.html
-- https://www.salaryswish.com/players/eric-gordon
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'eric-gordon', 201569, 'Eric Gordon', 'SG', NULL,
    75, 215, '1988-12-25', 'USA', 'Indiana', NULL,
    2008, 7, 18, 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 57, 46, 1669, 765, 113, 15, 98, 154, 28, 18, 107, 63,
        268, 564, 124, 301, 105, 135, 0.6136, 0.5851, 0.186, 12.1, 1.4, -2.3, -0.1),
    ('TOT', 2022, 69, 58, 1965, 856, 134, 16, 118, 183, 43, 25, 104, 78,
        291, 653, 132, 356, 142, 173, 0.5870, 0.5467, 0.178, 11.8, 2.3, -1.9, 0.1),
    ('HOU', 2022, 47, 47, 1418, 615, 97, 12, 85, 136, 30, 17, 83, 45,
        210, 478, 85, 245, 110, 135, 0.5722, 0.5282, 0.181, 11.4, 1.1, -2.6, -0.2),
    ('LAC', 2022, 22, 11, 547, 241, 37, 4, 33, 47, 13, 8, 21, 33,
        81, 175, 47, 111, 32, 38, 0.6285, 0.5971, 0.17, 13.1, 1.2, 0, 0.3),
    ('PHX', 2023, 68, 24, 1893, 749, 122, 16, 106, 139, 66, 30, 73, 79,
        274, 618, 150, 397, 51, 64, 0.5796, 0.5647, 0.165, 10.8, 2.5, -1.7, 0.1),
    ('PHI', 2024, 39, 13, 768, 266, 46, 8, 38, 65, 26, 12, 28, 32,
        87, 204, 56, 137, 36, 48, 0.5908, 0.5637, 0.144, 10.8, 0.9, -1.6, 0.1),
    ('PHI', 2025, 6, 0, 74, 33, 2, 1, 1, 3, 4, 1, 3, 3,
        12, 21, 8, 14, 1, 2, 0.7541, 0.7619, 0.142, 14.4, 0.2, 2.4, 0.1);
