-- https://www.nba.com/stats/player/1631094?PerMode=Totals
-- https://www.basketball-reference.com/players/b/banchpa01.html
-- https://www.salaryswish.com/players/paolo-banchero

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'paolo-banchero', 1631094, 'Paolo Banchero', 'PF', NULL,
    82, 250, '2002-11-12', 'USA', 'Duke', 'Duke',
    2022, 1, 4, '5', 15334769
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2022, 72, 72, 2430, 1437, 497, 84, 413, 269, 60, 39, 200, 160,
        479, 1122, 85, 285, 394, 534, 0.529, 0.465, 0.275, 14.9, 2.4, -1.5, 0.3),
    ('ORL', 2023, 80, 80, 2799, 1804, 554, 82, 472, 431, 71, 47, 247, 153,
        640, 1407, 119, 351, 405, 559, 0.546, 0.497, 0.297, 17.3, 5.3, 1.3, 2.3),
    ('ORL', 2024, 46, 46, 1582, 1191, 345, 51, 294, 219, 36, 28, 136, 97,
        412, 911, 87, 272, 280, 385, 0.551, 0.500, 0.336, 20.0, 3.5, 3.5, 2.2),
    ('ORL', 2025, 72, 72, 2502, 1599, 604, 85, 519, 373, 51, 40, 222, 144,
        529, 1152, 84, 275, 457, 590, 0.566, 0.496, 0.276, 17.6, 5.0, 1.4, 2.1);
