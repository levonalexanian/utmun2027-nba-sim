-- https://www.basketball-reference.com/players/o/oubreke01.html
-- https://www.nba.com/stats/player/1626162
-- https://www.salaryswish.com/players/kelly-oubrejr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kelly-oubre-jr', 1626162, 'Kelly Oubre Jr.', 'SF', NULL,
    80, 210, '1995-12-09', 'USA', 'Kansas', 'Kansas',
    2015, 15, 11, '9', 8382150
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 76, 13, 1999, 1137, 302, 79, 223, 84, 77, 31, 67, 189,
        410, 932, 191, 553, 126, 189, 0.560, 0.542, 0.230, 14.9, 3.3, -1.4, 0.3),
    ('CHA', 2022, 48, 40, 1548, 972, 249, 65, 184, 54, 68, 18, 64, 141,
        353, 819, 108, 339, 158, 208, 0.534, 0.497, 0.265, 14.8, 1.7, -1.1, 0.3),
    ('PHI', 2023, 68, 52, 2055, 1049, 341, 94, 247, 101, 77, 47, 87, 194,
        387, 878, 101, 325, 174, 232, 0.535, 0.498, 0.224, 13.5, 3.0, -2.3, -0.1),
    ('PHI', 2024, 60, 57, 2078, 906, 368, 97, 271, 108, 92, 30, 80, 180,
        348, 741, 71, 242, 139, 185, 0.551, 0.518, 0.189, 13.5, 2.6, -2.3, -0.1),
    ('PHI', 2025, 50, 41, 1574, 705, 252, 50, 202, 80, 68, 24, 69, 127,
        254, 544, 86, 239, 111, 145, 0.580, 0.546, 0.182, 13.0, 2.7, -1.4, 0.2);
