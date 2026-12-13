-- https://www.nba.com/stats/player/1642262
-- https://www.basketball-reference.com/players/w/willico04.html
-- https://www.salaryswish.com/players/cody-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cody-williams', 1642262, 'Cody Williams', 'SG', 'SF',
    80, 190, '2004-11-20', 'USA', 'Colorado', 'Colorado',
    2024, 10, 2, '5', 5642480
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2024, 50, 21, 1060, 230, 113, 27, 86, 59, 23, 16, 44, 95,
        83, 257, 35, 135, 29, 40, 0.419, 0.391, 0.125, 3.7, -1.2, -7.3, -1.4),
    ('UTA', 2025, 67, 41, 1631, 588, 198, 61, 137, 137, 51, 26, 73, 122,
        238, 509, 28, 131, 84, 119, 0.524, 0.495, 0.160, 9.6, 0.1, -5.5, -1.5);
