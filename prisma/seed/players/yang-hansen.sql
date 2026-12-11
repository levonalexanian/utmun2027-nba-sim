-- https://www.nba.com/stats/player/1642905
-- https://www.basketball-reference.com/players/y/yangha01.html
-- https://www.salaryswish.com/players/hansen-yang

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'yang-hansen', 1642905, 'Yang Hansen', 'C', NULL,
    85, 270, '2005-06-26', 'China', 'Qingdao Eagles',
    2025, 16, 1, '16', 4422360
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2025, 43, 1, 300, 95, 66, 20, 46, 22, 3, 10, 32, 43,
        31, 100, 5, 42, 28, 34, 0.413, 0.335, 0.199, 3.7, -0.5, -9.5, -0.6);
