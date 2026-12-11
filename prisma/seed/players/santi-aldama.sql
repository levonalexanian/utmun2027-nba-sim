-- https://www.nba.com/stats/player/1630583
-- https://www.basketball-reference.com/players/a/aldamsa01.html
-- https://www.salaryswish.com/players/santi-aldama

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'santi-aldama', 1630583, 'Santi Aldama', 'PF', NULL,
    84, 215, '2001-01-10', 'Spain', 'Loyola-Maryland', 'Loyola-Maryland',
    2021, 30, 5, '7', 18485916
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 32, 0, 360, 132, 87, 33, 54, 21, 6, 10, 16, 36,
        53, 132, 6, 48, 20, 32, 0.452, 0.424, 0.184, 10.2, 0.3, -5.7, -0.3),
    ('MEM', 2022, 77, 20, 1682, 696, 371, 85, 286, 97, 45, 48, 60, 143,
        247, 525, 94, 266, 108, 144, 0.591, 0.560, 0.160, 13.9, 4.6, 0.5, 1.1),
    ('MEM', 2023, 61, 35, 1618, 654, 352, 72, 280, 138, 43, 54, 69, 89,
        247, 568, 106, 304, 54, 87, 0.539, 0.528, 0.179, 13.1, 2.4, -0.2, 0.7),
    ('MEM', 2024, 65, 16, 1660, 811, 416, 94, 322, 188, 52, 29, 71, 76,
        313, 648, 120, 326, 65, 94, 0.588, 0.576, 0.185, 16.8, 5, 3.2, 2.2),
    ('MEM', 2025, 43, 11, 1198, 602, 287, 67, 220, 126, 37, 31, 55, 69,
        228, 476, 70, 200, 76, 114, 0.572, 0.553, 0.202, 16.3, 2.3, 1.7, 1.1);
