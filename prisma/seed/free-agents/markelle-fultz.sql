-- https://www.nba.com/stats/player/1628365
-- https://www.basketball-reference.com/players/f/fultzma01.html
-- https://www.salaryswish.com/players/markelle-fultz
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'markelle-fultz', 1628365, 'Markelle Fultz', 'PG', NULL,
    76, 209, '1998-05-29', 'USA', 'Washington', NULL,
    2017, 1, 9, 188932
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 18, 3, 360, 195, 49, 4, 45, 99, 20, 5, 40, 22,
        83, 175, 4, 17, 25, 31, 0.5169, 0.4857, 0.275, 17.7, 0.4, 0.2, 0.2),
    ('ORL', 2022, 60, 60, 1778, 837, 234, 69, 165, 341, 87, 26, 139, 131,
        349, 679, 27, 87, 112, 143, 0.5641, 0.5339, 0.213, 16.6, 3.7, 0.5, 1.2),
    ('ORL', 2023, 43, 18, 910, 335, 138, 56, 82, 120, 42, 15, 50, 65,
        154, 326, 4, 18, 23, 33, 0.4919, 0.4785, 0.188, 12.6, 1.3, -1.4, 0.1),
    ('SAC', 2024, 21, 0, 184, 61, 20, 6, 14, 27, 10, 2, 15, 12,
        28, 67, 4, 8, 1, 1, 0.4523, 0.4478, 0.193, 8.9, -0.1, -4.7, -0.1),
    ('TOR', 2025, 5, 0, 36, 4, 1, 0, 1, 8, 2, 0, 4, 2,
        2, 11, 0, 0, 0, 0, 0.1818, 0.1818, 0.179, -2, -0.2, -16.3, -0.1);
