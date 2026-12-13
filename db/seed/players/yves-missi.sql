-- https://www.nba.com/stats/player/1642274
-- https://www.basketball-reference.com/players/m/missiyv01.html
-- https://www.salaryswish.com/players/yves-missi

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'yves-missi', 1642274, 'Yves Missi', 'C', NULL,
    83, 235, '2004-05-14', 'Cameroon', 'Baylor', 'Baylor',
    2024, 21, 2, '21', 3153040
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2024, 73, 67, 1956, 665, 601, 255, 346, 99, 37, 98, 82, 145,
        269, 492, 0, 1, 127, 204, 0.572, 0.547, 0.143, 15.4, 3.6, -3, -0.5),
    ('NOP', 2025, 66, 14, 1297, 377, 385, 183, 202, 84, 20, 101, 54, 113,
        160, 294, 0, 1, 57, 102, 0.556, 0.544, 0.126, 15, 2.7, -1.7, 0.1);
