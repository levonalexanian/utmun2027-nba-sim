-- https://www.basketball-reference.com/players/h/harpero02.html
-- https://www.nba.com/stats/player/1631199
-- https://www.salaryswish.com/players/ron-harper-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ron-harper-jr', 1631199, 'Ron Harper Jr.', 'SF', 'SG',
    77, 233, '2000-04-12', 'USA', 'Rutgers', 'Rutgers',
    NULL, NULL, 4, '13', 123045
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2022, 9, 0, 48, 20, 7, 3, 4, 4, 0, 1, 0, 3,
        8, 16, 3, 9, 1, 1, 0.608, 0.594, 0.146, 15.7, 0.2, 1.2, 0.0),
    ('TOR', 2023, 1, 0, 4, 0, 0, 0, 0, 1, 0, 0, 0, 2,
        0, 0, 0, 0, 0, 0, NULL, NULL, 0.000, 0.0, 0.0, -8.8, 0.0),
    ('DET', 2024, 1, 0, 17, 4, 7, 4, 3, 2, 0, 0, 0, 0,
        1, 8, 0, 6, 2, 2, 0.225, 0.125, 0.220, 7.9, 0.0, -14.7, 0.0),
    ('BOS', 2025, 29, 3, 318, 123, 48, 15, 33, 22, 10, 9, 8, 20,
        46, 110, 28, 80, 3, 4, 0.550, 0.545, 0.164, 13.1, 0.8, 1.1, 0.3);
