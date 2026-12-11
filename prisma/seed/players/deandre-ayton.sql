-- https://www.nba.com/stats/player/1629028
-- https://www.basketball-reference.com/players/a/aytonde01.html
-- https://www.salaryswish.com/players/deandre-ayton
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/deandre-ayton/1061507/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deandre-ayton', 1629028, 'Deandre Ayton', 'C', NULL,
    84, 252, '1998-07-23', 'Bahamas', 'Arizona', 'Arizona',
    2018, 1, 8, '5', 33654814
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 58, 58, 1713, 997, 593, 149, 444, 84, 40, 40, 91, 142,
        442, 697, 7, 19, 106, 142, 0.656, 0.639, 0.214, 21.9, 7.3, 2.8, 2.1),
    ('PHX', 2022, 67, 67, 2035, 1203, 667, 172, 495, 115, 37, 53, 120, 190,
        522, 887, 7, 24, 152, 200, 0.617, 0.592, 0.229, 19.9, 6.2, 0.9, 1.5),
    ('POR', 2023, 55, 55, 1784, 920, 609, 176, 433, 90, 56, 42, 99, 109,
        427, 749, 1, 10, 65, 79, 0.587, 0.571, 0.211, 18.9, 3.9, 0.3, 1),
    ('POR', 2024, 40, 40, 1206, 576, 406, 124, 282, 64, 31, 39, 69, 88,
        265, 468, 6, 32, 40, 60, 0.583, 0.573, 0.194, 17.7, 2.8, -0.7, 0.4),
    ('LAL', 2025, 72, 72, 1958, 897, 575, 185, 390, 59, 41, 70, 83, 157,
        403, 601, 0, 0, 91, 141, 0.676, 0.671, 0.167, 18.2, 6.2, -0.9, 0.6);
