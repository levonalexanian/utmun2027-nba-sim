-- https://www.nba.com/stats/player/1642846
-- https://www.basketball-reference.com/players/b/baileac01.html
-- https://www.salaryswish.com/players/ace-bailey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ace-bailey', 1642846, 'Ace Bailey', 'SF', NULL,
    81, 200, '2006-08-13', 'USA', 'Rutgers', 'Rutgers',
    2025, 5, 1, '19', 9019840
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2025, 72, 61, 1988, 993, 302, 104, 198, 131, 60, 49, 107, 193,
        395, 892, 137, 398, 66, 88, 0.533, 0.520, 0.214, 11.6, -0.1, -4.4, -1.2);
