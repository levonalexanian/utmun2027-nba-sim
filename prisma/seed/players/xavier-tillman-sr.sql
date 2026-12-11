-- https://www.nba.com/stats/player/1630214?PerMode=Totals
-- https://www.basketball-reference.com/players/t/tillmxa01.html
-- https://www.salaryswish.com/players/xavier-tillman-sr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'xavier-tillman-sr', 1630214, 'Xavier Tillman Sr.', 'C', 'PF',
    80, 245, '1999-01-12', 'USA', 'Michigan State', 'Michigan State',
    2020, 35, 6, '26', 2546675
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 53, 2, 701, 252, 161, 66, 95, 62, 49, 15, 34, 63,
        98, 216, 10, 49, 46, 71, 0.510, 0.477, 0.164, 15.1, 1.8, 0.7, 0.5),
    ('MEM', 2022, 61, 29, 1180, 429, 307, 121, 186, 96, 58, 29, 44, 97,
        188, 306, 4, 15, 49, 89, 0.621, 0.621, 0.137, 17.3, 4.2, 1.9, 1.2),
    ('TOT', 2023, 54, 15, 975, 284, 211, 70, 141, 77, 51, 44, 34, 75,
        121, 279, 20, 81, 22, 50, 0.472, 0.470, 0.148, 12.2, 1.4, -1.2, 0.2),
    ('MEM', 2023, 34, 13, 700, 204, 157, 56, 101, 57, 42, 35, 29, 60,
        87, 213, 12, 53, 18, 43, 0.440, 0.437, 0.160, 11.8, 0.6, -1.7, 0.1),
    ('BOS', 2023, 20, 2, 274, 80, 54, 14, 40, 20, 9, 9, 5, 15,
        34, 66, 8, 28, 4, 7, 0.579, 0.576, 0.118, 13.3, 0.8, 0.0, 0.1),
    ('BOS', 2024, 33, 2, 231, 34, 43, 10, 33, 7, 11, 5, 14, 18,
        13, 53, 5, 32, 3, 4, 0.310, 0.292, 0.131, 2.4, -0.3, -8.1, -0.4),
    ('TOT', 2025, 30, 1, 184, 44, 43, 19, 24, 13, 9, 5, 8, 15,
        20, 46, 3, 18, 1, 4, 0.461, 0.467, 0.131, 11.0, 0.3, -1.8, 0.0),
    ('BOS', 2025, 14, 1, 111, 31, 25, 10, 15, 5, 6, 2, 5, 9,
        14, 31, 3, 15, 0, 0, 0.500, 0.500, 0.141, 11.2, 0.2, -1.2, 0.0),
    ('CHA', 2025, 16, 0, 72, 13, 18, 9, 9, 8, 3, 3, 3, 6,
        6, 15, 0, 3, 1, 4, 0.388, 0.400, 0.116, 10.8, 0.1, -2.8, 0.0);
