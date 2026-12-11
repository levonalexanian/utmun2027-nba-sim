-- https://www.nba.com/stats/player/1630529
-- https://www.basketball-reference.com/players/j/joneshe01.html
-- https://www.salaryswish.com/players/herbert-jones

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'herb-jones', 1630529, 'Herbert Jones', 'SF', 'PF',
    79, 206, '1998-10-06', 'USA', 'Alabama', 'Alabama',
    2021, 35, 5, '2', 13937574
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2021, 78, 69, 2335, 742, 296, 98, 198, 167, 130, 60, 100, 238,
        274, 576, 57, 169, 137, 163, 0.573, 0.525, 0.137, 12.3, 4.6, -0.5, 0.9),
    ('NOP', 2022, 66, 66, 1951, 649, 269, 97, 172, 162, 103, 42, 88, 208,
        235, 501, 56, 167, 123, 161, 0.567, 0.525, 0.145, 12.1, 4.2, -0.3, 0.8),
    ('NOP', 2023, 76, 76, 2321, 837, 272, 74, 198, 199, 105, 62, 93, 224,
        293, 588, 114, 273, 137, 158, 0.636, 0.595, 0.141, 13.2, 6.3, 0.6, 1.6),
    ('NOP', 2024, 20, 20, 648, 205, 78, 22, 56, 65, 37, 9, 35, 66,
        75, 172, 22, 72, 33, 40, 0.541, 0.500, 0.146, 10.4, 0.4, -3.6, -0.3),
    ('NOP', 2025, 56, 56, 1588, 496, 190, 47, 143, 155, 88, 27, 73, 177,
        183, 478, 80, 259, 50, 62, 0.491, 0.467, 0.152, 9.1, 0.7, -3.1, -0.5);
