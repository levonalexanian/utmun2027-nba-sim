-- https://www.nba.com/stats/player/1630217?PerMode=Totals
-- https://www.basketball-reference.com/players/b/banede01.html
-- https://www.salaryswish.com/players/desmond-bane

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'desmond-bane', 1630217, 'Desmond Bane', 'SG', 'SF',
    78, 215, '1998-06-25', 'USA', 'TCU', 'TCU',
    2020, 30, 6, '3', 36725670
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 76, 76, 2266, 1384, 334, 46, 288, 208, 92, 29, 111, 196,
        508, 1101, 228, 523, 140, 155, 0.592, 0.565, 0.231, 17.6, 7.2, 2.7, 2.7),
    ('MEM', 2022, 58, 58, 1841, 1247, 291, 43, 248, 254, 56, 22, 126, 150,
        450, 939, 166, 407, 181, 205, 0.606, 0.568, 0.261, 19.1, 5.8, 3.5, 2.5),
    ('MEM', 2023, 42, 42, 1443, 997, 185, 36, 149, 230, 43, 22, 112, 120,
        360, 776, 137, 360, 140, 161, 0.589, 0.552, 0.285, 18.5, 3.1, 2.8, 1.7),
    ('MEM', 2024, 69, 68, 2205, 1327, 418, 62, 356, 369, 80, 28, 169, 164,
        493, 1018, 164, 418, 177, 198, 0.600, 0.565, 0.233, 17.9, 6.5, 3.2, 2.9),
    ('ORL', 2025, 82, 82, 2756, 1647, 338, 98, 240, 338, 86, 37, 164, 252,
        583, 1205, 167, 427, 314, 346, 0.607, 0.553, 0.233, 16.9, 7.4, 1.4, 2.3);
