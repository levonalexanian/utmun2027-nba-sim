-- https://www.nba.com/stats/player/1631221
-- https://www.basketball-reference.com/players/g/gilleco01.html
-- https://www.salaryswish.com/players/collin-gillespie

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'collin-gillespie', 1631221, 'Collin Gillespie', 'PG', NULL,
    73, 195, '1999-06-25', 'USA', 'Villanova', 'Villanova',
    NULL, NULL, 3, '12', 2378870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2023, 24, 0, 225, 87, 21, 1, 20, 27, 13, 0, 14, 24,
        32, 69, 15, 38, 8, 12, 0.586, 0.572, 0.171, 11, 0.4, -2.7, 0),
    ('PHX', 2024, 33, 9, 461, 194, 78, 22, 56, 78, 21, 5, 17, 30,
        68, 158, 39, 90, 19, 22, 0.578, 0.554, 0.177, 16.8, 1.3, 2.5, 0.5),
    ('PHX', 2025, 80, 58, 2282, 1012, 327, 89, 238, 371, 99, 16, 125, 130,
        352, 842, 232, 578, 76, 87, 0.575, 0.556, 0.187, 15.3, 6.2, 2.5, 2.6);
