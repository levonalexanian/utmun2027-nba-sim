-- https://www.basketball-reference.com/players/c/clownno01.html
-- https://www.nba.com/stats/player/1641730
-- https://www.salaryswish.com/players/noah-clowney

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'noah-clowney', 1641730, 'Noah Clowney', 'PF', 'C',
    82, 210, '2004-07-14', 'USA', 'Alabama', 'Alabama',
    2023, 21, 3, '21', 3398640
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2023, 23, 4, 370, 133, 81, 26, 55, 18, 8, 16, 15, 25,
        50, 93, 12, 33, 21, 30, 0.626, 0.602, 0.142, 14.2, 0.9, -0.7, 0.1),
    ('BKN', 2024, 46, 20, 1042, 420, 181, 43, 138, 40, 24, 21, 46, 105,
        133, 372, 87, 261, 67, 80, 0.516, 0.474, 0.190, 9.2, 0.5, -4.1, -0.5),
    ('BKN', 2025, 66, 60, 1780, 809, 273, 52, 221, 108, 50, 45, 102, 168,
        250, 631, 129, 392, 180, 224, 0.554, 0.498, 0.204, 11.2, 1.1, -3.4, -0.6);
