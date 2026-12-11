-- https://www.nba.com/stats/player/1642863
-- https://www.basketball-reference.com/players/m/maluakh01.html
-- https://www.salaryswish.com/players/khaman-maluach

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'khaman-maluach', 1642863, 'Khaman Maluach', 'C', NULL,
    85, 250, '2006-09-14', 'South Sudan', 'Duke', 'Duke',
    2025, 10, 1, '10', 6016080
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2025, 46, 1, 411, 139, 133, 49, 84, 6, 5, 33, 25, 43,
        56, 105, 5, 21, 22, 31, 0.586, 0.557, 0.148, 14, 0.8, -3.7, -0.2);
