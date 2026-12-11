-- https://www.nba.com/stats/player/1642261
-- https://www.basketball-reference.com/players/k/knechda01.html
-- https://www.salaryswish.com/players/dalton-knecht

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dalton-knecht', 1642261, 'Dalton Knecht', 'SF', 'SG',
    78, 215, '2001-04-19', 'USA', 'Tennessee', 'Tennessee',
    2024, 17, 2, '4', 3910160
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2024, 78, 16, 1494, 706, 216, 37, 179, 66, 24, 8, 37, 93,
        257, 557, 128, 340, 64, 84, 0.594, 0.576, 0.185, 12.7, 2.7, -1.8, 0.1),
    ('LAL', 2025, 54, 1, 553, 228, 75, 14, 61, 21, 11, 11, 23, 45,
        87, 191, 38, 111, 16, 22, 0.568, 0.555, 0.177, 10.1, 0.4, -3.6, -0.2);
