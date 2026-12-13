-- https://www.basketball-reference.com/players/g/georgpa01.html
-- https://www.nba.com/stats/player/202331
-- https://www.salaryswish.com/players/paul-george

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'paul-george', 202331, 'Paul George', 'PF', 'SF',
    80, 230, '1990-05-02', 'USA', 'Fresno State', 'Fresno State',
    2010, 10, 16, '8', 51666090
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 31, 31, 1077, 754, 213, 12, 201, 176, 67, 13, 126, 74,
        268, 636, 91, 257, 127, 148, 0.538, 0.493, 0.337, 18.6, 1.3, 3.7, 1.6),
    ('LAC', 2022, 56, 56, 1939, 1332, 342, 45, 297, 288, 83, 20, 176, 159,
        459, 1004, 158, 426, 256, 294, 0.588, 0.536, 0.295, 19.6, 4.6, 2.8, 2.3),
    ('LAC', 2023, 74, 74, 2502, 1671, 388, 37, 351, 262, 113, 37, 153, 202,
        582, 1236, 243, 588, 264, 291, 0.613, 0.569, 0.266, 19.3, 7.3, 3.2, 3.3),
    ('PHI', 2024, 41, 41, 1334, 665, 219, 24, 195, 178, 75, 20, 106, 101,
        245, 570, 96, 268, 79, 97, 0.543, 0.514, 0.235, 14.5, 1.0, -0.4, 0.5),
    ('PHI', 2025, 37, 37, 1135, 641, 196, 20, 176, 133, 62, 16, 64, 84,
        225, 513, 100, 255, 91, 111, 0.570, 0.536, 0.233, 16.7, 2.5, 1.7, 1.1);
