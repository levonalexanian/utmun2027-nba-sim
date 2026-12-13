-- https://www.basketball-reference.com/players/w/walkeja01.html
-- https://www.nba.com/stats/player/1631133
-- https://www.salaryswish.com/players/jabari-walker

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jabari-walker', 1631133, 'Jabari Walker', 'PF', NULL,
    79, 237, '2002-07-30', 'USA', 'Colorado', 'Colorado',
    2022, 57, 4, '33', 1167176
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2022, 56, 0, 619, 216, 131, 48, 83, 34, 10, 13, 29, 69,
        83, 198, 16, 56, 34, 45, 0.496, 0.460, 0.173, 9.6, 0.2, -6.1, -0.6),
    ('POR', 2023, 72, 23, 1701, 638, 508, 151, 357, 71, 42, 22, 66, 173,
        234, 509, 41, 139, 129, 171, 0.546, 0.500, 0.163, 13.0, 2.9, -3.3, -0.6),
    ('POR', 2024, 60, 1, 749, 313, 211, 59, 152, 37, 33, 6, 34, 87,
        118, 229, 28, 72, 49, 71, 0.601, 0.576, 0.163, 15.0, 2.0, -0.8, 0.2),
    ('PHI', 2025, 64, 6, 762, 276, 192, 72, 120, 34, 23, 13, 27, 103,
        97, 213, 32, 95, 50, 68, 0.568, 0.531, 0.150, 12.5, 1.7, -2.7, -0.1);
