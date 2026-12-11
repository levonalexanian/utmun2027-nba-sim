-- https://www.nba.com/stats/player/1629637
-- https://www.basketball-reference.com/players/h/hayesja02.html
-- https://www.salaryswish.com/players/jaxson-hayes

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaxson-hayes', 1629637, 'Jaxson Hayes', 'C', 'PF',
    84, 220, '2000-05-23', 'USA', 'Texas', 'Texas',
    2019, 8, 7, '11', 3449323
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 70, 28, 1398, 654, 315, 115, 200, 43, 33, 55, 54, 155,
        245, 398, 20, 57, 144, 188, 0.680, 0.641, 0.164, 18.5, 5.1, 0.2, 0.8),
    ('NOP', 2022, 47, 2, 610, 233, 132, 39, 93, 34, 20, 19, 31, 67,
        86, 156, 3, 29, 58, 83, 0.605, 0.561, 0.157, 13.7, 1.5, -1.2, 0.1),
    ('LAL', 2023, 70, 5, 877, 303, 211, 69, 142, 33, 34, 29, 43, 123,
        126, 175, 0, 8, 51, 82, 0.718, 0.720, 0.125, 14, 2.5, -1.9, 0),
    ('LAL', 2024, 56, 35, 1093, 383, 269, 78, 191, 58, 31, 51, 43, 136,
        161, 223, 0, 3, 61, 98, 0.720, 0.722, 0.124, 15.8, 3.7, -0.3, 0.5),
    ('LAL', 2025, 66, 9, 1207, 497, 271, 99, 172, 59, 29, 52, 31, 127,
        198, 262, 3, 3, 98, 150, 0.758, 0.761, 0.130, 18.3, 5, 1.2, 1);
