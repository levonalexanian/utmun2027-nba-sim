-- https://www.nba.com/stats/player/1631200
-- https://www.basketball-reference.com/players/m/murrakr01.html
-- https://www.salaryswish.com/players/kris-murray

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kris-murray', 1631200, 'Kris Murray', 'SF', 'PF',
    80, 218, '2000-08-19', 'USA', 'Iowa', 'Iowa',
    2023, 23, 3, '24', 3132000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2023, 62, 29, 1348, 376, 224, 85, 139, 80, 53, 21, 55, 92,
        145, 366, 49, 183, 37, 56, 0.481, 0.463, 0.141, 9.0, 0.7, -3.6, -0.6),
    ('POR', 2024, 69, 6, 1040, 287, 182, 76, 106, 68, 35, 17, 43, 66,
        117, 279, 27, 120, 26, 57, 0.472, 0.468, 0.139, 9.1, 0.7, -3.0, -0.3),
    ('POR', 2025, 57, 15, 1333, 331, 206, 90, 116, 81, 51, 22, 47, 92,
        129, 276, 34, 122, 39, 57, 0.550, 0.529, 0.106, 9.6, 2.2, -1.5, 0.2);
