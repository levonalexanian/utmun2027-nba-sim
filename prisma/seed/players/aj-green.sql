-- https://www.nba.com/stats/player/1631260
-- https://www.basketball-reference.com/players/g/greenaj01.html
-- https://www.salaryswish.com/players/aj-green

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aj-green', 1631260, 'AJ Green', 'SG', NULL,
    76, 190, '1999-09-27', 'USA', 'Northern Iowa', 'Northern Iowa',
    NULL, NULL, 4, '20', 2301587
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2022, 35, 1, 345, 154, 45, 6, 39, 22, 6, 0, 9, 31,
        53, 125, 44, 105, 4, 4, 0.607, 0.600, 0.166, 11.5, 0.8, -0.9, 0.1),
    ('MIL', 2023, 56, 0, 614, 252, 64, 9, 55, 30, 9, 4, 12, 49,
        83, 196, 69, 169, 17, 19, 0.617, 0.599, 0.152, 10.5, 1.1, -2.1, 0),
    ('MIL', 2024, 73, 7, 1659, 541, 174, 18, 156, 108, 37, 7, 40, 157,
        182, 424, 155, 363, 22, 27, 0.621, 0.612, 0.126, 9.2, 2.8, -2.2, -0.1),
    ('MIL', 2025, 78, 68, 2270, 809, 213, 29, 184, 152, 39, 8, 75, 179,
        262, 618, 232, 554, 53, 62, 0.627, 0.612, 0.140, 9.4, 2.4, -3.3, -0.8);
