-- https://www.basketball-reference.com/players/s/scheiba01.html
-- https://www.nba.com/stats/player/1631248
-- https://www.salaryswish.com/players/baylor-scheierman

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'baylor-scheierman', 1631248, 'Baylor Scheierman', 'SG', 'SF',
    78, 205, '2000-09-26', 'USA', 'Creighton', 'Creighton',
    2024, 30, 2, '55', 2619000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2024, 31, 2, 384, 113, 65, 19, 46, 33, 17, 2, 12, 22,
        39, 110, 26, 82, 9, 12, 0.490, 0.473, 0.145, 10.3, 0.7, -1.7, 0.0),
    ('BOS', 2025, 77, 20, 1429, 427, 269, 57, 212, 116, 42, 6, 46, 108,
        151, 333, 97, 243, 28, 31, 0.616, 0.599, 0.119, 11.6, 3.8, 0.6, 0.9);
