-- https://www.nba.com/stats/player/201599
-- https://www.basketball-reference.com/players/j/jordade01.html
-- https://www.salaryswish.com/players/deandre-jordan

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deandre-jordan', 201599, 'DeAndre Jordan', 'C', NULL,
    83, 265, '1988-07-21', 'USA', 'Texas A&M', 'Texas A&M',
    2008, 35, 18, '9', 3592381
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 48, 20, 622, 206, 264, 83, 181, 21, 12, 35, 37, 71,
        92, 143, 0, 0, 22, 40, 0.641, 0.643, 0.139, 17.2, 1.9, -1.4, 0.1),
    ('LAL', 2021, 32, 19, 408, 132, 172, 51, 121, 13, 10, 26, 21, 50,
        60, 89, 0, 0, 12, 26, 0.657, 0.674, 0.128, 17.5, 1.3, -0.6, 0.2),
    ('PHI', 2021, 16, 1, 214, 74, 92, 32, 60, 8, 2, 9, 16, 21,
        32, 54, 0, 0, 10, 14, 0.615, 0.593, 0.160, 16.5, 0.6, -2.9, 0),
    ('DEN', 2022, 39, 8, 586, 199, 202, 52, 150, 34, 12, 23, 48, 71,
        88, 115, 1, 1, 22, 48, 0.731, 0.770, 0.137, 14.7, 1.4, -1.8, 0),
    ('DEN', 2023, 36, 2, 396, 142, 157, 54, 103, 26, 6, 16, 23, 56,
        58, 93, 0, 0, 26, 53, 0.610, 0.624, 0.154, 16, 1.2, -1.7, 0),
    ('DEN', 2024, 56, 5, 691, 209, 284, 84, 200, 53, 16, 27, 40, 74,
        91, 140, 0, 0, 27, 64, 0.621, 0.650, 0.128, 15.4, 1.8, -1.2, 0.2),
    ('NOP', 2025, 12, 7, 199, 53, 76, 26, 50, 11, 4, 10, 9, 16,
        21, 32, 0, 0, 11, 17, 0.671, 0.656, 0.101, 15.7, 0.6, -0.2, 0.1);
