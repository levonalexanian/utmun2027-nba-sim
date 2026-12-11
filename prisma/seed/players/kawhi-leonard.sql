-- https://www.nba.com/stats/player/202695
-- https://www.basketball-reference.com/players/l/leonaka01.html
-- https://www.salaryswish.com/players/kawhi-leonard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kawhi-leonard', 202695, 'Kawhi Leonard', 'SF', NULL,
    78, 225, '1991-06-29', 'USA', 'San Diego State', 'San Diego State',
    2011, 15, 14, '2', 50000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2022, 52, 50, 1748, 1239, 338, 57, 281, 204, 72, 28, 88, 84,
        446, 871, 104, 250, 243, 279, 0.623, 0.572, 0.270, 23.9, 7.1, 6.1, 3.5),
    ('LAC', 2023, 68, 68, 2330, 1613, 416, 84, 332, 244, 111, 59, 119, 97,
        610, 1162, 140, 336, 253, 286, 0.626, 0.585, 0.265, 23.2, 8.9, 5.5, 4.4),
    ('LAC', 2024, 37, 37, 1180, 796, 219, 35, 184, 116, 59, 17, 72, 56,
        310, 623, 78, 190, 98, 121, 0.589, 0.560, 0.277, 20.5, 3.5, 3.1, 1.5),
    ('LAC', 2025, 65, 65, 2085, 1813, 413, 71, 342, 234, 122, 27, 133, 78,
        635, 1258, 172, 445, 371, 416, 0.629, 0.573, 0.335, 27.9, 9.2, 8, 5.3);
