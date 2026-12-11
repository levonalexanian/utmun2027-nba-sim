-- https://www.nba.com/stats/player/203999
-- https://www.basketball-reference.com/players/j/jokicni01.html
-- https://www.salaryswish.com/players/nikola-jokic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nikola-jokic', 203999, 'Nikola Jokić', 'C', NULL,
    83, 284, '1995-02-19', 'Serbia', 'Mega Basket',
    2014, 41, 11, '15', 55224526
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 74, 74, 2476, 2004, 1019, 206, 813, 584, 109, 63, 281, 191,
        764, 1311, 97, 288, 379, 468, 0.661, 0.620, 0.319, 32.8, 15.2, 13.7, 9.8),
    ('DEN', 2022, 69, 69, 2323, 1690, 817, 167, 650, 678, 87, 47, 247, 174,
        646, 1022, 57, 149, 341, 415, 0.701, 0.660, 0.272, 31.5, 14.9, 13.0, 8.8),
    ('DEN', 2023, 79, 79, 2737, 2085, 976, 223, 753, 708, 108, 68, 237, 194,
        822, 1411, 83, 231, 358, 438, 0.650, 0.612, 0.293, 31.0, 17.0, 13.2, 10.6),
    ('DEN', 2024, 70, 70, 2571, 2071, 892, 200, 692, 716, 127, 45, 230, 160,
        786, 1364, 138, 331, 361, 451, 0.663, 0.627, 0.295, 32.0, 16.4, 13.3, 9.8),
    ('DEN', 2025, 65, 65, 2265, 1799, 836, 192, 644, 697, 92, 53, 243, 173,
        644, 1132, 112, 295, 399, 480, 0.670, 0.618, 0.304, 32.3, 14.9, 14.2, 9.2);
