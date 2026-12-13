-- https://www.nba.com/stats/player/1642855
-- https://www.basketball-reference.com/players/e/essenno01.html
-- https://www.salaryswish.com/players/noa-essengue
-- https://www.nba.com/draft/2025/prospects/noa-essengue

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'noa-essengue', 1642855, 'Noa Essengue', 'PF', NULL,
    80, 194, '2006-12-18', 'France', NULL, 'Ratiopharm Ulm',
    2025, 12, 1, '24', 5429520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2025, 2, 0, 6, 0, 0, 0, 0, 0, 1, 0, 0, 1,
        0, 3, 0, 2, 0, 0, 0.000, 0.000, 0.208, -11.9, -0.1, -23.7, 0);
