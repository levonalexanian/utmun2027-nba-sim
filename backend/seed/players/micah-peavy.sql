-- https://www.nba.com/stats/player/1642877
-- https://www.basketball-reference.com/players/p/peavymi01.html
-- https://www.salaryswish.com/players/micah-peavy

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'micah-peavy', 1642877, 'Micah Peavy', 'SG', NULL,
    79, 215, '2001-07-16', 'USA', 'Georgetown', 'Georgetown',
    2025, 40, 1, '14', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2025, 61, 4, 913, 262, 117, 46, 71, 61, 43, 9, 20, 96,
        106, 275, 28, 108, 22, 29, 0.455, 0.436, 0.140, 8.3, 0.4, -5.2, -0.7);
