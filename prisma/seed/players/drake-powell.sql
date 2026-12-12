-- https://www.basketball-reference.com/players/p/poweldr01.html
-- https://www.nba.com/stats/player/1642962
-- https://www.salaryswish.com/players/drake-powell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'drake-powell', 1642962, 'Drake Powell', 'SG', NULL,
    77, 195, '2005-09-08', 'USA', 'North Carolina', 'North Carolina',
    2025, 22, 1, '4', 3272240
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 63, 24, 1320, 408, 111, 21, 90, 91, 36, 14, 60, 89,
        144, 358, 51, 182, 69, 77, 0.521, 0.473, 0.149, 7.3, -0.1, -6.0, -1.3);
