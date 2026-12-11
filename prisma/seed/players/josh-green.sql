-- https://www.nba.com/stats/player/1630182?PerMode=Totals
-- https://www.basketball-reference.com/players/g/greenjo02.html
-- https://www.salaryswish.com/players/josh-green

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'josh-green', 1630182, 'Josh Green', 'SG', 'SF',
    78, 200, '2000-11-16', 'Australia', 'Arizona', 'Arizona',
    2020, 18, 6, '10', 13666667
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 67, 3, 1039, 319, 161, 52, 109, 79, 45, 14, 44, 115,
        130, 256, 28, 78, 31, 45, 0.578, 0.562, 0.139, 11.9, 2.4, -1.0, 0.3),
    ('DAL', 2022, 60, 21, 1539, 546, 182, 55, 127, 103, 42, 5, 72, 156,
        205, 382, 68, 169, 68, 94, 0.645, 0.626, 0.146, 11.2, 2.6, -2.4, -0.2),
    ('DAL', 2023, 57, 33, 1505, 469, 184, 40, 144, 130, 47, 9, 60, 107,
        179, 374, 72, 187, 39, 57, 0.588, 0.575, 0.131, 9.9, 2.2, -2.7, -0.3),
    ('CHA', 2024, 68, 67, 1888, 506, 172, 56, 116, 108, 74, 15, 70, 165,
        180, 421, 97, 248, 49, 72, 0.559, 0.543, 0.118, 7.8, 1.5, -4.3, -1.1),
    ('CHA', 2025, 58, 0, 908, 249, 102, 45, 57, 47, 35, 6, 35, 64,
        83, 181, 58, 138, 25, 28, 0.644, 0.619, 0.106, 9.7, 1.9, -0.7, 0.3);
