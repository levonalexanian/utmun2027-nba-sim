-- https://www.nba.com/stats/player/1642281
-- https://www.basketball-reference.com/players/t/tysonja01.html
-- https://www.salaryswish.com/players/jaylon-tyson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaylon-tyson', 1642281, 'Jaylon Tyson', 'SG', NULL,
    78, 215, '2002-12-02', 'USA', 'California', 'California',
    2024, 20, 2, '20', 3392480
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2024, 47, 3, 453, 167, 96, 37, 59, 44, 13, 3, 26, 50,
        64, 149, 20, 58, 19, 24, 0.523, 0.497, 0.174, 11.1, 0.8, -2.7, -0.1),
    ('CLE', 2025, 66, 42, 1777, 872, 338, 118, 220, 147, 54, 28, 99, 164,
        330, 670, 133, 298, 79, 107, 0.608, 0.592, 0.193, 14.8, 4, 0.1, 0.9);
