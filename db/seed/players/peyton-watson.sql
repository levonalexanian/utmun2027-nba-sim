-- https://www.nba.com/stats/player/1631212
-- https://www.basketball-reference.com/players/w/watsope01.html
-- https://www.salaryswish.com/players/peyton-watson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'peyton-watson', 1631212, 'Peyton Watson', 'SF', 'SG',
    80, 200, '2002-09-11', 'USA', 'UCLA', 'UCLA',
    2022, 30, 4, '8', 4356476
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2022, 23, 2, 186, 75, 37, 8, 29, 11, 2, 11, 8, 14,
        29, 59, 6, 14, 11, 20, 0.553, 0.542, 0.177, 12.8, 0.3, -2.8, 0.0),
    ('DEN', 2023, 80, 4, 1488, 532, 258, 56, 202, 86, 42, 88, 58, 143,
        208, 447, 45, 152, 71, 106, 0.539, 0.516, 0.162, 11.8, 2.5, -2.2, -0.1),
    ('DEN', 2024, 68, 18, 1656, 551, 233, 47, 186, 94, 48, 93, 56, 123,
        204, 428, 48, 136, 95, 137, 0.564, 0.533, 0.139, 11.4, 2.5, -1.8, 0.1),
    ('DEN', 2025, 54, 40, 1598, 789, 264, 49, 215, 111, 50, 61, 93, 136,
        285, 581, 81, 197, 138, 189, 0.594, 0.560, 0.206, 14.3, 2.6, -1.2, 0.3);
