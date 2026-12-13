-- https://www.nba.com/stats/player/1628378
-- https://www.basketball-reference.com/players/m/mitchdo01.html
-- https://www.salaryswish.com/players/donovan-mitchell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'donovan-mitchell', 1628378, 'Donovan Mitchell', 'SG', NULL,
    74, 215, '1996-09-07', 'USA', 'Louisville', 'Louisville',
    2017, 13, 9, '45', 46394100
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 67, 67, 2266, 1733, 282, 55, 227, 358, 99, 12, 200, 164,
        617, 1376, 232, 654, 267, 313, 0.572, 0.533, 0.329, 21.6, 7.2, 4.3, 3.6),
    ('CLE', 2022, 68, 68, 2432, 1922, 289, 63, 226, 301, 99, 27, 180, 168,
        679, 1402, 245, 635, 319, 368, 0.614, 0.572, 0.321, 22.9, 8.9, 6.3, 5),
    ('CLE', 2023, 55, 55, 1942, 1463, 280, 46, 234, 333, 101, 30, 154, 118,
        503, 1089, 182, 494, 275, 318, 0.595, 0.545, 0.314, 22.1, 6.4, 5.8, 3.9),
    ('CLE', 2024, 71, 71, 2232, 1701, 322, 57, 265, 354, 95, 17, 149, 140,
        585, 1320, 233, 633, 298, 362, 0.575, 0.531, 0.309, 20.9, 7.6, 3.7, 3.2),
    ('CLE', 2025, 70, 70, 2342, 1952, 316, 50, 266, 398, 104, 20, 198, 163,
        678, 1403, 224, 616, 372, 430, 0.613, 0.563, 0.322, 22.9, 8.2, 5.1, 4.2);
