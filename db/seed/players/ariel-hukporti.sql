-- https://www.basketball-reference.com/players/h/hukpoar01.html
-- https://www.nba.com/stats/player/1630574
-- https://www.salaryswish.com/players/ariel-hukporti
-- https://www.nba.com/draft/2024/prospects/ariel-hukporti-2

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ariel-hukporti', 1630574, 'Ariel Hukporti', 'C', NULL,
    84, 246, '2002-04-12', 'Germany', 'MHP Riesen Ludwigsburg',
    2024, 58, 2, '55', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2024, 25, 1, 217, 48, 51, 14, 37, 11, 1, 15, 21, 32,
        21, 31, 0, 0, 6, 13, 0.654, 0.677, 0.116, 7.6, 0.1, -5.6, -0.2),
    ('NYK', 2025, 54, 5, 498, 117, 159, 56, 103, 29, 9, 26, 32, 67,
        45, 80, 1, 4, 26, 33, 0.619, 0.569, 0.109, 11.9, 1.2, -2.3, 0.0);
