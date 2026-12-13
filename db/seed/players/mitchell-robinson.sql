-- https://www.basketball-reference.com/players/r/robinmi01.html
-- https://www.nba.com/stats/player/1629011
-- https://www.salaryswish.com/players/mitchell-robinson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mitchell-robinson', 1629011, 'Mitchell Robinson', 'C', NULL,
    84, 240, '1998-04-01', 'USA', 'Chalmette High School',
    2018, 36, 8, '23', 12954546
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 72, 62, 1848, 610, 617, 295, 322, 38, 58, 133, 60, 195,
        261, 343, 0, 0, 88, 181, 0.722, 0.761, 0.114, 20.7, 8.5, 2.2, 2.0),
    ('NYK', 2022, 59, 58, 1589, 435, 555, 267, 288, 53, 56, 109, 41, 160,
        188, 280, 0, 0, 59, 122, 0.652, 0.671, 0.101, 18.9, 6.5, 2.4, 1.7),
    ('NYK', 2023, 31, 21, 768, 173, 263, 142, 121, 18, 37, 35, 25, 55,
        73, 127, 0, 0, 27, 66, 0.554, 0.575, 0.102, 16.1, 2.5, 0.0, 0.4),
    ('NYK', 2024, 17, 3, 290, 87, 101, 52, 49, 13, 16, 18, 10, 26,
        37, 56, 0, 0, 13, 19, 0.676, 0.661, 0.111, 20.4, 1.3, 3.3, 0.4),
    ('NYK', 2025, 60, 16, 1175, 340, 525, 252, 273, 52, 56, 70, 41, 127,
        149, 206, 0, 0, 42, 103, 0.676, 0.723, 0.107, 21.1, 5.8, 3.5, 1.6);
