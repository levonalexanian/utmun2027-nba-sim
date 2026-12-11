-- https://www.nba.com/stats/player/203110
-- https://www.basketball-reference.com/players/g/greendr01.html
-- https://www.salaryswish.com/players/draymond-green

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'draymond-green', 203110, 'Draymond Green', 'PF', 'SF',
    78, 230, '1990-03-04', 'USA', 'Michigan State', 'Michigan State',
    2012, 35, 14, '23', 25892857
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2021, 46, 44, 1329, 346, 336, 45, 291, 320, 61, 50, 139, 136,
        135, 257, 16, 54, 60, 91, 0.582, 0.556, 0.143, 14.3, 3.6, 3.2, 1.8),
    ('GSW', 2022, 73, 73, 2297, 617, 525, 66, 459, 500, 74, 60, 204, 229,
        250, 474, 40, 131, 77, 108, 0.592, 0.570, 0.132, 12.2, 4.7, 0.8, 1.6),
    ('GSW', 2023, 55, 52, 1490, 475, 398, 76, 322, 332, 55, 47, 135, 166,
        185, 372, 51, 129, 54, 74, 0.587, 0.566, 0.153, 14.5, 3.6, 2.4, 1.6),
    ('GSW', 2024, 68, 66, 1983, 613, 414, 74, 340, 383, 99, 70, 174, 219,
        216, 509, 80, 246, 101, 147, 0.534, 0.503, 0.159, 12.4, 3.7, 0.5, 1.3),
    ('GSW', 2025, 68, 68, 1869, 570, 375, 55, 320, 376, 61, 42, 181, 197,
        205, 491, 101, 310, 59, 84, 0.540, 0.520, 0.161, 10.4, 1.7, -1.4, 0.3);
