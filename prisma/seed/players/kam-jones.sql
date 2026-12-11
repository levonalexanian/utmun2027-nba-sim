-- https://www.nba.com/stats/player/1642880
-- https://www.basketball-reference.com/players/j/joneska03.html
-- https://www.salaryswish.com/players/kam-jones

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kam-jones', 1642880, 'Kam Jones', 'SG', NULL,
    76, 200, '2002-02-25', 'USA', 'Marquette', 'Marquette',
    2025, 38, 1, '7', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2025, 37, 7, 616, 162, 60, 15, 45, 119, 18, 0, 36, 39,
        68, 169, 22, 75, 4, 8, 0.470, 0.467, 0.144, 8.2, 0, -6.2, -0.6);
