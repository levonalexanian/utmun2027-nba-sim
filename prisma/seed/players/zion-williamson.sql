-- https://www.nba.com/stats/player/1629627
-- https://www.basketball-reference.com/players/w/willizi01.html
-- https://www.salaryswish.com/players/zion-williamson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'zion-williamson', 1629627, 'Zion Williamson', 'PF', NULL,
    78, 284, '2000-07-06', 'USA', 'Duke', 'Duke',
    2019, 1, 6, '1', 39446090
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2022, 29, 29, 956, 754, 202, 58, 144, 133, 32, 16, 99, 65,
        285, 469, 7, 19, 177, 248, 0.652, 0.615, 0.304, 25.2, 3.6, 5.8, 1.9),
    ('NOP', 2023, 70, 70, 2207, 1601, 406, 122, 284, 352, 77, 47, 193, 159,
        624, 1094, 6, 18, 347, 494, 0.610, 0.573, 0.297, 22.8, 7.5, 3.8, 3.3),
    ('NOP', 2024, 30, 30, 857, 737, 216, 76, 140, 159, 37, 27, 90, 82,
        288, 508, 3, 13, 158, 241, 0.600, 0.570, 0.347, 27.3, 2.5, 7, 1.9),
    ('NOP', 2025, 62, 55, 1841, 1302, 353, 125, 228, 199, 60, 34, 126, 141,
        484, 807, 1, 4, 333, 465, 0.644, 0.600, 0.257, 22.6, 6.1, 2.9, 2.3);
