-- https://www.basketball-reference.com/players/t/traorno01.html
-- https://www.nba.com/stats/player/1642849
-- https://www.salaryswish.com/players/nolan-traore
-- https://www.nba.com/draft/2025/team-profiles/2025-brooklyn-nets

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nolan-traore', 1642849, 'Nolan Traoré', 'PG', NULL,
    75, 185, '2006-05-28', 'France', 'Saint-Quentin Basket-Ball',
    2025, 19, 1, '88', 3811560
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 56, 31, 1243, 499, 99, 14, 85, 213, 45, 23, 129, 119,
        182, 479, 61, 192, 74, 94, 0.479, 0.444, 0.228, 7.9, -1.6, -6.8, -1.5);
