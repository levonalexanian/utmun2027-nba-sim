-- https://www.nba.com/stats/player/1641774?PerMode=Totals
-- https://www.basketball-reference.com/players/v/vukcetr01.html
-- https://www.salaryswish.com/players/tristan-vukcevic
-- https://hoops-hype-us-east1-664912083968.us-east1.run.app/salaries/players/tristan-vukcevic/1350809/
-- https://www.nba.com/gamenotes/wizards.pdf

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tristan-vukcevic', 1641774, 'Tristan Vukčević', 'C', 'PF',
    84, 220, '2003-03-11', 'Serbia', 'Partizan Belgrade',
    2023, 42, 3, '00', 3256068
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2023, 10, 4, 153, 85, 36, 6, 30, 13, 5, 7, 10, 28,
        29, 67, 10, 36, 17, 22, 0.554, 0.507, 0.239, 13.9, 0.1, -3.6, -0.1),
    ('WAS', 2024, 35, 1, 513, 330, 130, 26, 104, 39, 11, 23, 42, 57,
        120, 242, 38, 102, 52, 67, 0.608, 0.574, 0.257, 17.8, 0.7, -0.5, 0.2),
    ('WAS', 2025, 49, 12, 671, 441, 147, 32, 115, 55, 23, 33, 62, 82,
        152, 317, 50, 144, 87, 111, 0.603, 0.558, 0.266, 17.8, 0.8, 0.0, 0.3);
