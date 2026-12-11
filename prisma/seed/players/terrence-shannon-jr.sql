-- https://www.nba.com/stats/player/1630545
-- https://www.basketball-reference.com/players/s/shannte01.html
-- https://www.salaryswish.com/players/terrence-shannon-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'terrence-shannon-jr', 1630545, 'Terrence Shannon Jr.', 'SG', NULL,
    78, 215, '2000-07-30', 'USA', 'Illinois', 'Illinois',
    2024, 27, 2, '1', 2674080
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2024, 32, 1, 339, 138, 47, 10, 37, 32, 7, 5, 15, 27,
        55, 114, 11, 31, 17, 21, 0.560, 0.531, 0.177, 11.9, 0.6, -2.1, 0),
    ('MIN', 2025, 43, 2, 538, 241, 49, 10, 39, 38, 14, 1, 24, 50,
        77, 171, 31, 76, 56, 70, 0.597, 0.541, 0.177, 11.1, 1, -3.6, -0.2);
