-- https://www.nba.com/stats/player/201942
-- https://www.basketball-reference.com/players/d/derozde01.html
-- https://www.salaryswish.com/players/demar-derozan
-- https://fanspo.com/nba/players/demar-derozan/201942/contract

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'demar-derozan', 201942, 'DeMar DeRozan', 'SF', 'SG',
    78, 220, '1989-08-07', 'USA', 'Southern California', 'Southern California',
    2009, 9, 17, '10', 24570000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 76, 76, 2743, 2118, 392, 56, 336, 374, 68, 24, 181, 178,
        774, 1535, 50, 142, 520, 593, 0.590, 0.521, 0.318, 23.1, 8.8, 2.5, 3.1),
    ('CHI', 2022, 74, 74, 2682, 1816, 343, 34, 309, 377, 83, 36, 153, 186,
        657, 1303, 46, 142, 456, 523, 0.592, 0.522, 0.278, 20.6, 8.5, 2, 2.6),
    ('CHI', 2023, 79, 79, 2989, 1897, 340, 43, 297, 421, 90, 45, 135, 161,
        650, 1355, 75, 225, 522, 612, 0.584, 0.507, 0.258, 19.7, 9.2, 1.8, 2.8),
    ('SAC', 2024, 77, 77, 2768, 1710, 298, 50, 248, 342, 62, 32, 105, 150,
        624, 1308, 84, 256, 378, 441, 0.569, 0.509, 0.250, 17.7, 7.1, -0.1, 1.3),
    ('SAC', 2025, 77, 77, 2406, 1419, 226, 35, 191, 316, 80, 23, 96, 149,
        499, 1005, 47, 147, 374, 431, 0.594, 0.520, 0.228, 17.8, 5.6, -0.1, 1.1);
