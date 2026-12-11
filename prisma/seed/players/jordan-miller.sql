-- https://www.nba.com/stats/player/1641757
-- https://www.basketball-reference.com/players/m/millejo02.html
-- https://www.salaryswish.com/players/jordan-miller
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/jordan-miller/1134092/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-miller', 1641757, 'Jordan Miller', 'SF', NULL,
    77, 194, '2000-01-23', 'USA', 'Miami', 'Miami',
    2023, 48, 3, '22', 1101910
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2023, 8, 0, 28, 13, 5, 3, 2, 0, 0, 0, 1, 2,
        5, 9, 1, 2, 2, 2, 0.658, 0.611, 0.170, 14.1, 0.1, -3.8, 0),
    ('LAC', 2024, 37, 0, 420, 152, 58, 23, 35, 34, 17, 5, 26, 26,
        58, 134, 8, 38, 28, 35, 0.509, 0.463, 0.182, 10.5, 0.4, -2.8, -0.1),
    ('LAC', 2025, 60, 1, 1325, 598, 182, 50, 132, 136, 45, 11, 63, 62,
        212, 399, 38, 110, 136, 175, 0.628, 0.579, 0.180, 15.9, 3.5, 0.2, 0.8);
