-- https://www.nba.com/stats/player/1628964
-- https://www.basketball-reference.com/players/b/bambamo01.html
-- https://www.salaryswish.com/players/mo-bamba
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'mo-bamba', 1628964, 'Mo Bamba', 'C', NULL,
    84, 231, '1998-05-12', 'USA', 'Texas', NULL,
    2018, 6, 8, 548899
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 71, 69, 1824, 756, 572, 148, 424, 85, 38, 118, 77, 182,
        296, 617, 107, 281, 57, 73, 0.5823, 0.5665, 0.172, 16.5, 4.5, 0.7, 1.2),
    ('TOT', 2022, 49, 7, 769, 323, 225, 58, 167, 46, 13, 43, 30, 105,
        117, 241, 48, 124, 41, 62, 0.6020, 0.5851, 0.166, 15.7, 2.2, 0.5, 0.5),
    ('LAL', 2022, 9, 1, 88, 33, 41, 11, 30, 4, 1, 5, 8, 19,
        11, 27, 5, 16, 6, 11, 0.5182, 0.5000, 0.191, 11.4, 0.1, -5.5, -0.1),
    ('ORL', 2022, 40, 6, 681, 290, 184, 47, 137, 42, 12, 38, 22, 86,
        106, 214, 43, 108, 35, 51, 0.6133, 0.5958, 0.163, 16.3, 2.1, 1.3, 0.6),
    ('PHI', 2023, 57, 17, 740, 253, 238, 77, 161, 41, 22, 60, 39, 101,
        97, 198, 25, 64, 34, 50, 0.5750, 0.5530, 0.151, 15.4, 2, -1, 0.2),
    ('TOT', 2024, 32, 2, 413, 138, 145, 32, 113, 18, 9, 31, 20, 56,
        52, 112, 15, 54, 19, 27, 0.5570, 0.5312, 0.152, 13.9, 1, -0.9, 0.1),
    ('LAC', 2024, 28, 2, 352, 128, 120, 26, 94, 16, 9, 28, 19, 49,
        48, 103, 15, 50, 17, 25, 0.5614, 0.5388, 0.165, 14.5, 0.9, -0.2, 0.2),
    ('NOP', 2024, 4, 0, 61, 10, 25, 6, 19, 2, 0, 3, 1, 7,
        4, 9, 0, 4, 2, 2, 0.5061, 0.4444, 0.075, 10.6, 0.1, -4.5, 0),
    ('TOT', 2025, 4, 0, 44, 10, 22, 10, 12, 1, 0, 3, 2, 6,
        5, 11, 0, 0, 0, 0, 0.4545, 0.4545, 0.122, 12.9, 0.1, -8, -0.1),
    ('TOR', 2025, 2, 0, 6, 0, 2, 1, 1, 0, 0, 1, 0, 2,
        0, 2, 0, 0, 0, 0, 0.0000, 0.0000, 0.143, -2.8, 0, -21.3, 0),
    ('UTA', 2025, 2, 0, 38, 10, 20, 9, 11, 1, 0, 2, 2, 4,
        5, 9, 0, 0, 0, 0, 0.5556, 0.5556, 0.119, 15.4, 0.1, -5.9, 0);
