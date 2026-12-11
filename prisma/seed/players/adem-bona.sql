-- https://www.basketball-reference.com/players/b/bonaad01.html
-- https://www.nba.com/stats/player/1641737
-- https://www.salaryswish.com/players/adem-bona

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'adem-bona', 1641737, 'Adem Bona', 'C', 'PF',
    82, 235, '2003-03-28', 'Nigeria', 'UCLA', 'UCLA',
    2024, 41, 2, '30', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2024, 58, 11, 905, 337, 245, 92, 153, 27, 26, 69, 61, 125,
        135, 192, 0, 1, 67, 100, 0.714, 0.703, 0.143, 16.5, 2.3, -2.7, -0.2),
    ('PHI', 2025, 71, 18, 1234, 344, 307, 128, 179, 32, 30, 82, 56, 153,
        131, 220, 2, 6, 80, 113, 0.638, 0.600, 0.111, 12.8, 2.9, -2.9, -0.3);
