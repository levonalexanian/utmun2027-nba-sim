-- https://www.nba.com/stats/player/1628374
-- https://www.basketball-reference.com/players/m/markkla01.html
-- https://www.salaryswish.com/players/lauri-markkanen

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'lauri-markkanen', 1628374, 'Lauri Markkanen', 'PF', 'SF',
    85, 240, '1997-05-22', 'Finland', 'Arizona', 'Arizona',
    2017, 7, 9, '23', 46394100
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 61, 61, 1878, 900, 345, 59, 286, 81, 45, 30, 54, 130,
        313, 703, 136, 380, 138, 159, 0.582, 0.542, 0.195, 14.7, 5.0, 0.4, 1.1),
    ('UTA', 2022, 66, 66, 2272, 1691, 570, 130, 440, 123, 42, 38, 127, 137,
        571, 1145, 200, 511, 349, 399, 0.640, 0.586, 0.266, 22.1, 8.2, 3.8, 3.3),
    ('UTA', 2023, 55, 55, 1820, 1278, 449, 122, 327, 110, 50, 26, 77, 100,
        427, 890, 175, 439, 249, 277, 0.631, 0.578, 0.250, 21.5, 6.2, 3.6, 2.6),
    ('UTA', 2024, 47, 47, 1476, 892, 278, 72, 206, 70, 33, 17, 66, 79,
        296, 700, 138, 399, 162, 185, 0.571, 0.521, 0.240, 15.6, 2.2, -0.3, 0.7),
    ('UTA', 2025, 42, 42, 1443, 1123, 289, 84, 205, 89, 42, 21, 63, 77,
        384, 805, 115, 324, 240, 268, 0.608, 0.548, 0.281, 21.1, 3.5, 2.6, 1.6);
