-- https://www.nba.com/stats/player/1641871
-- https://www.basketball-reference.com/players/r/reathdu01.html
-- https://www.salaryswish.com/players/duop-reath
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'duop-reath', 1641871, 'Duop Reath', 'C', NULL,
    82, 245, '1996-06-26', 'South Sudan', 'Lee College, LSU', NULL,
    NULL, NULL, 3, 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2023, 68, 20, 1214, 617, 250, 93, 157, 67, 33, 38, 52, 161,
        230, 499, 88, 245, 69, 93, 0.5714, 0.5491, 0.207, 15.1, 2.4, -0.9, 0.3),
    ('POR', 2024, 46, 0, 469, 194, 92, 44, 48, 26, 12, 14, 16, 41,
        70, 166, 34, 106, 20, 22, 0.5521, 0.5241, 0.17, 13.7, 1, -0.3, 0.2),
    ('POR', 2025, 32, 0, 258, 94, 38, 10, 28, 10, 5, 8, 7, 28,
        33, 74, 23, 55, 5, 6, 0.6133, 0.6014, 0.132, 10.6, 0.6, -0.9, 0.1);
