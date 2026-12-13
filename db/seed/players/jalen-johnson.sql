-- https://www.nba.com/stats/player/1630552?PerMode=Totals
-- https://www.basketball-reference.com/players/j/johnsja05.html
-- https://www.salaryswish.com/players/jalen-johnson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-johnson', 1630552, 'Jalen Johnson', 'SF', 'PF',
    80, 219, '2001-12-18', 'USA', 'Duke', 'Duke',
    2021, 20, 5, '1', 30000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 22, 0, 120, 52, 26, 2, 24, 3, 3, 2, 9, 9,
        22, 41, 3, 13, 5, 7, 0.590, 0.573, 0.193, 11.3, 0.0, -4.9, -0.1),
    ('ATL', 2022, 70, 6, 1042, 395, 282, 51, 231, 83, 38, 34, 41, 113,
        158, 322, 30, 104, 49, 78, 0.554, 0.537, 0.160, 14.1, 2.1, 0.3, 0.6),
    ('ATL', 2023, 56, 52, 1889, 896, 488, 74, 414, 203, 67, 47, 101, 133,
        359, 702, 71, 200, 107, 147, 0.584, 0.562, 0.191, 16.3, 3.8, 1.2, 1.5),
    ('ATL', 2024, 36, 36, 1284, 680, 359, 62, 297, 181, 56, 36, 106, 67,
        271, 542, 44, 141, 94, 126, 0.569, 0.541, 0.225, 17.3, 2.4, 1.8, 1.2),
    ('ATL', 2025, 72, 72, 2532, 1621, 740, 101, 639, 566, 89, 31, 244, 151,
        600, 1228, 120, 341, 301, 382, 0.581, 0.537, 0.270, 20.4, 7.5, 4.2, 4.0);
