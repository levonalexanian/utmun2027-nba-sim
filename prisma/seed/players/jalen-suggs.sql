-- https://www.nba.com/stats/player/1630591?PerMode=Totals
-- https://www.basketball-reference.com/players/s/suggsja01.html
-- https://www.salaryswish.com/players/jalen-suggs

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-suggs', 1630591, 'Jalen Suggs', 'PG', NULL,
    77, 205, '2001-06-03', 'USA', 'Gonzaga', 'Gonzaga',
    2021, 5, 5, '4', 35000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 48, 45, 1307, 564, 171, 26, 145, 209, 59, 19, 143, 142,
        198, 548, 42, 196, 126, 163, 0.455, 0.400, 0.253, 8.6, -1.6, -5.6, -1.2),
    ('ORL', 2022, 53, 19, 1246, 524, 161, 55, 106, 155, 67, 27, 94, 120,
        186, 444, 66, 202, 86, 119, 0.528, 0.493, 0.203, 12.5, 1.4, -1.0, 0.3),
    ('ORL', 2023, 75, 75, 2025, 943, 229, 48, 181, 205, 106, 47, 132, 205,
        336, 714, 153, 385, 118, 156, 0.602, 0.578, 0.197, 14.1, 4.7, 1.0, 1.5),
    ('ORL', 2024, 35, 35, 1002, 567, 141, 23, 118, 129, 51, 33, 102, 98,
        197, 481, 76, 242, 97, 110, 0.536, 0.489, 0.275, 14.4, 1.1, 0.4, 0.6),
    ('ORL', 2025, 57, 56, 1574, 786, 220, 36, 184, 312, 105, 40, 152, 145,
        282, 649, 122, 360, 100, 117, 0.561, 0.529, 0.229, 15.6, 2.7, 2.5, 1.8);
