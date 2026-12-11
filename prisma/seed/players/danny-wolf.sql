-- https://www.basketball-reference.com/players/w/wolfda01.html
-- https://www.nba.com/stats/player/1642874
-- https://www.salaryswish.com/players/danny-wolf

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'danny-wolf', 1642874, 'Danny Wolf', 'PF', 'C',
    83, 250, '2004-05-05', 'USA', 'Michigan', 'Michigan',
    2025, 27, 1, '2', 2701280
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 57, 15, 1187, 508, 281, 57, 224, 127, 30, 32, 73, 126,
        178, 440, 68, 211, 84, 109, 0.521, 0.482, 0.206, 12.3, 0.8, -2.5, -0.2);
