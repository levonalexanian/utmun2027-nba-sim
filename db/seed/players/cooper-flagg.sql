-- https://www.nba.com/stats/player/1642843
-- https://www.basketball-reference.com/players/f/flaggco01.html
-- https://www.salaryswish.com/players/cooper-flagg

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cooper-flagg', 1642843, 'Cooper Flagg', 'SF', NULL,
    81, 205, '2006-12-21', 'USA', 'Duke', 'Duke',
    2025, 1, 1, '32', 13825920
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2025, 70, 70, 2344, 1473, 466, 86, 380, 316, 84, 64, 161, 142,
        559, 1194, 72, 244, 283, 342, 0.548, 0.498, 0.269, 17.9, 3.8, 1.4, 2);
