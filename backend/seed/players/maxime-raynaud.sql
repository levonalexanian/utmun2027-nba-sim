-- https://www.nba.com/stats/player/1642875
-- https://www.basketball-reference.com/players/r/raynama01.html
-- https://www.salaryswish.com/players/maxime-raynaud

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'maxime-raynaud', 1642875, 'Maxime Raynaud', 'C', NULL,
    85, 250, '2003-04-07', 'France', 'Stanford', 'Stanford',
    2025, 42, 1, '42', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2025, 74, 56, 1964, 922, 556, 142, 414, 100, 38, 39, 94, 170,
        383, 671, 24, 74, 132, 168, 0.619, 0.589, 0.182, 16, 3.6, -2.4, -0.2);
