-- https://www.basketball-reference.com/players/e/edgecvj01.html
-- https://www.nba.com/stats/player/1642845
-- https://www.salaryswish.com/players/vj-edgecombe
-- https://www.nba.com/draft/2025/draft-board

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'vj-edgecombe', 1642845, 'VJ Edgecombe', 'SG', 'SF',
    76, 190, '2005-07-30', 'Bahamas', 'Baylor', 'Baylor',
    2025, 3, 1, '77', 11108880
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2025, 75, 75, 2623, 1199, 423, 122, 301, 315, 107, 39, 137, 214,
        451, 1030, 149, 421, 148, 181, 0.540, 0.510, 0.201, 14.0, 4.4, -0.5, 1.0);
