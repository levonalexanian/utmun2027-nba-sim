-- https://www.basketball-reference.com/players/d/dadiepa01.html
-- https://www.nba.com/stats/player/1642359
-- https://www.salaryswish.com/players/pacome-dadiet
-- https://www.nba.com/knicks/news/pacome-dadiet-signed-by-knicks

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pacome-dadiet', 1642359, 'Pacôme Dadiet', 'SG', 'PF',
    81, 210, '2005-07-27', 'France', 'Ratiopharm Ulm',
    2024, 25, 2, '4', 2373000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2024, 18, 0, 111, 30, 18, 3, 15, 5, 3, 2, 4, 7,
        10, 31, 6, 19, 4, 6, 0.446, 0.419, 0.147, 6.3, 0.0, -6.5, -0.1),
    ('NYK', 2025, 29, 0, 136, 48, 27, 4, 23, 12, 3, 1, 3, 8,
        16, 48, 7, 32, 9, 11, 0.454, 0.406, 0.176, 9.6, 0.2, -3.3, 0.0);
