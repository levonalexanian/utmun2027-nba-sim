-- https://www.nba.com/stats/player/1642954
-- https://www.basketball-reference.com/players/r/richawi02.html
-- https://www.salaryswish.com/players/will-richard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'will-richard', 1642954, 'Will Richard', 'SG', 'PG',
    75, 206, '2002-12-24', 'USA', 'Florida', 'Florida',
    2025, 56, 1, '3', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2025, 69, 21, 1377, 441, 172, 67, 105, 93, 80, 9, 53, 131,
        162, 346, 71, 212, 46, 54, 0.596, 0.571, 0.130, 11, 2.5, -1.7, 0.1);
