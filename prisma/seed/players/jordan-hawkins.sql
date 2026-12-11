-- https://www.nba.com/stats/player/1641722
-- https://www.basketball-reference.com/players/h/hawkijo01.html
-- https://www.salaryswish.com/players/jordan-hawkins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-hawkins', 1641722, 'Jordan Hawkins', 'SG', NULL,
    77, 190, '2002-04-29', 'USA', 'Connecticut', 'Connecticut',
    2023, 14, 3, '24', 4741320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2023, 67, 10, 1161, 524, 148, 29, 119, 70, 19, 7, 40, 72,
        174, 456, 109, 298, 67, 80, 0.533, 0.501, 0.199, 10.2, 1.3, -3.1, -0.3),
    ('NOP', 2024, 56, 9, 1321, 604, 158, 25, 133, 66, 30, 23, 58, 51,
        207, 556, 110, 332, 80, 98, 0.504, 0.471, 0.210, 9.6, -0.5, -5.4, -1.2),
    ('NOP', 2025, 51, 1, 692, 258, 88, 20, 68, 42, 13, 10, 34, 30,
        94, 257, 47, 135, 23, 27, 0.480, 0.457, 0.182, 7.6, -0.4, -6.2, -0.7);
