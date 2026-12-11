-- https://www.nba.com/stats/player/1641740
-- https://www.basketball-reference.com/players/c/clarkja02.html
-- https://www.salaryswish.com/players/jaylen-clark

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaylen-clark', 1641740, 'Jaylen Clark', 'SG', NULL,
    77, 205, '2001-10-13', 'USA', 'UCLA', 'UCLA',
    2023, 53, 2, '22', 2191897
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2024, 40, 4, 522, 163, 53, 26, 27, 26, 36, 2, 8, 61,
        56, 120, 22, 51, 29, 37, 0.598, 0.558, 0.120, 12, 1.6, -0.2, 0.2),
    ('MIN', 2025, 68, 1, 888, 275, 120, 54, 66, 43, 47, 9, 23, 87,
        99, 228, 33, 101, 44, 67, 0.534, 0.507, 0.133, 10.3, 1.7, -2.4, -0.1);
