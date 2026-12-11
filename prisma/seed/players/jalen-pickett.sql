-- https://www.nba.com/stats/player/1629618
-- https://www.basketball-reference.com/players/p/pickeja02.html
-- https://www.salaryswish.com/players/jalen-pickett

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-pickett', 1629618, 'Jalen Pickett', 'SG', 'PG',
    74, 202, '1999-10-22', 'USA', 'Penn State', 'Penn State',
    2023, 32, 3, '24', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2023, 27, 0, 122, 42, 14, 1, 13, 21, 4, 0, 9, 13,
        15, 35, 9, 25, 3, 4, 0.571, 0.557, 0.164, 9.7, 0.2, -3.3, 0.0),
    ('DEN', 2024, 49, 4, 666, 200, 71, 15, 56, 107, 19, 5, 24, 38,
        77, 180, 40, 101, 6, 8, 0.545, 0.539, 0.132, 10.9, 1.1, -1.5, 0.1),
    ('DEN', 2025, 50, 18, 806, 260, 114, 18, 96, 115, 13, 5, 34, 42,
        98, 232, 49, 127, 15, 19, 0.541, 0.528, 0.148, 10.3, 1.0, -2.3, -0.1);
