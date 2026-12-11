-- https://www.basketball-reference.com/players/p/pritcpa01.html
-- https://www.nba.com/stats/player/1630202
-- https://www.salaryswish.com/players/payton-pritchard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'payton-pritchard', 1630202, 'Payton Pritchard', 'PG', NULL,
    73, 195, '1998-01-28', 'USA', 'Oregon', 'Oregon',
    2020, 26, 6, '11', 7232143
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 71, 2, 1001, 442, 134, 32, 102, 139, 25, 6, 41, 61,
        160, 373, 101, 245, 21, 21, 0.578, 0.564, 0.186, 15.0, 3.1, 1.8, 1.0),
    ('BOS', 2022, 48, 3, 643, 270, 88, 25, 63, 64, 14, 1, 40, 37,
        101, 245, 56, 154, 12, 16, 0.536, 0.527, 0.198, 10.3, 0.6, -3.4, -0.2),
    ('BOS', 2023, 82, 5, 1825, 787, 265, 70, 195, 281, 39, 6, 61, 106,
        297, 635, 147, 382, 46, 56, 0.597, 0.583, 0.172, 15.3, 6.1, 1.0, 1.4),
    ('BOS', 2024, 80, 3, 2271, 1144, 307, 102, 205, 279, 70, 14, 83, 118,
        409, 866, 255, 626, 71, 84, 0.633, 0.620, 0.190, 17.6, 8.6, 3.5, 3.2),
    ('BOS', 2025, 79, 50, 2556, 1345, 312, 69, 243, 408, 58, 10, 109, 118,
        506, 1091, 212, 562, 121, 136, 0.584, 0.561, 0.214, 17.1, 8.5, 2.3, 2.8);
