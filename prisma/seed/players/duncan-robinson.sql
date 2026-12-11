-- https://www.nba.com/stats/player/1629130
-- https://www.basketball-reference.com/players/r/robindu01.html
-- https://www.salaryswish.com/players/duncan-robinson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'duncan-robinson', 1629130, 'Duncan Robinson', 'SG', 'SF',
    79, 215, '1994-04-22', 'USA', 'Michigan', 'Michigan',
    NULL, NULL, 8, '55', 16834692
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 79, 68, 2043, 863, 203, 24, 179, 129, 42, 14, 60, 201,
        290, 726, 232, 624, 51, 61, 0.573, 0.559, 0.177, 10.6, 3.9, -0.6, 0.7),
    ('MIA', 2022, 42, 1, 691, 268, 69, 8, 61, 46, 14, 0, 28, 77,
        88, 237, 63, 192, 29, 32, 0.534, 0.504, 0.179, 7.8, 0.5, -5, -0.5),
    ('MIA', 2023, 68, 36, 1905, 875, 173, 15, 158, 192, 46, 16, 95, 163,
        304, 675, 187, 473, 80, 90, 0.612, 0.589, 0.190, 12.2, 3.6, -0.9, 0.6),
    ('MIA', 2024, 74, 37, 1785, 817, 167, 18, 149, 176, 40, 6, 86, 135,
        290, 663, 190, 483, 47, 53, 0.595, 0.581, 0.192, 11.8, 2.7, -1.7, 0.1),
    ('DET', 2025, 77, 77, 2113, 939, 205, 29, 176, 159, 44, 22, 54, 168,
        318, 698, 220, 536, 83, 110, 0.629, 0.613, 0.158, 12.4, 6.1, 0.8, 1.5);
