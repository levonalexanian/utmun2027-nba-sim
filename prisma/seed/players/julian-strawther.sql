-- https://www.nba.com/stats/player/1631124
-- https://www.basketball-reference.com/players/s/strawju01.html
-- https://www.salaryswish.com/players/julian-strawther

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'julian-strawther', 1631124, 'Julian Strawther', 'SG', 'SF',
    78, 205, '2002-04-18', 'USA', 'Gonzaga', 'Gonzaga',
    2023, 29, 3, '3', 2674200
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2023, 50, 0, 545, 227, 61, 5, 56, 47, 17, 7, 23, 54,
        82, 222, 41, 138, 22, 31, 0.482, 0.462, 0.207, 8.2, 0.2, -6.0, -0.6),
    ('DEN', 2024, 65, 4, 1383, 588, 142, 17, 125, 83, 39, 16, 57, 151,
        210, 486, 94, 269, 74, 90, 0.559, 0.529, 0.178, 9.5, 1.3, -4.5, -0.9),
    ('DEN', 2025, 57, 14, 861, 413, 114, 12, 102, 61, 25, 6, 36, 73,
        149, 319, 58, 150, 57, 70, 0.590, 0.558, 0.194, 12.5, 1.3, -2.3, -0.1);
