-- https://www.nba.com/stats/player/1631121
-- https://www.basketball-reference.com/players/m/mcgowbr01.html
-- https://www.salaryswish.com/players/bryce-mcgowens
-- https://www.nba.com/stats/players/traditional?Season=2025-26&SeasonType=Regular%20Season&PerMode=Totals&TeamID=1610612740

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bryce-mcgowens', 1631121, 'Bryce McGowens', 'SG', NULL,
    78, 190, '2002-11-08', 'USA', 'Nebraska', 'Nebraska',
    2022, 40, 4, '11', 1347361
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2022, 46, 7, 787, 246, 93, 20, 73, 54, 15, 6, 43, 48,
        80, 202, 26, 80, 60, 80, 0.519, 0.460, 0.150, 7.2, 0.1, -6, -0.8),
    ('CHA', 2023, 59, 14, 882, 302, 102, 17, 85, 51, 21, 10, 30, 74,
        101, 230, 34, 102, 66, 85, 0.565, 0.513, 0.149, 9.3, 0.6, -4.9, -0.6),
    ('POR', 2024, 13, 0, 32, 13, 3, 2, 1, 2, 1, 0, 4, 3,
        4, 14, 0, 4, 5, 6, 0.391, 0.286, 0.268, 1.7, -0.1, -13.6, -0.1),
    ('NOP', 2025, 42, 13, 880, 340, 88, 12, 76, 62, 27, 8, 17, 88,
        114, 237, 38, 93, 74, 95, 0.610, 0.561, 0.140, 11.7, 1.7, -2.8, -0.2);
