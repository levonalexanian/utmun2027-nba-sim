-- https://www.nba.com/stats/player/1642948
-- https://www.basketball-reference.com/players/n/nembhry01.html
-- https://www.salaryswish.com/players/ryan-nembhard
-- https://gleague.nba.com/news/the-dallas-mavericks-sign-guard-ryan-nembhard-to-a-multi-year-contract

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ryan-nembhard', 1642948, 'Ryan Nembhard', 'PG', NULL,
    71, 180, '2003-03-10', 'Canada', 'Gonzaga', 'Gonzaga',
    2025, NULL, 1, '9', 958309
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2025, 60, 27, 1171, 397, 133, 13, 120, 316, 25, 2, 85, 86,
        162, 390, 48, 135, 25, 31, 0.492, 0.477, 0.175, 10.9, 0.8, -4.1, -0.6);
