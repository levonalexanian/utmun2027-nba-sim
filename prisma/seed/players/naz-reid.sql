-- https://www.nba.com/stats/player/1629675
-- https://www.basketball-reference.com/players/r/reidna01.html
-- https://www.salaryswish.com/players/naz-reid

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'naz-reid', 1629675, 'Naz Reid', 'C', 'PF',
    81, 264, '1999-08-26', 'USA', 'Louisiana State', 'Louisiana State',
    NULL, NULL, 7, '11', 21551724
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 77, 6, 1215, 637, 301, 102, 199, 71, 40, 71, 82, 172,
        233, 476, 57, 166, 114, 149, 0.588, 0.549, 0.214, 17.2, 3.2, 0, 0.6),
    ('MIN', 2022, 68, 11, 1251, 781, 333, 73, 260, 77, 42, 53, 92, 176,
        310, 577, 75, 217, 86, 127, 0.617, 0.602, 0.248, 18.5, 3, 1, 1),
    ('MIN', 2023, 81, 14, 1964, 1090, 423, 73, 350, 106, 63, 73, 111, 172,
        406, 851, 169, 408, 109, 148, 0.595, 0.576, 0.231, 16, 4.9, 1.5, 1.7),
    ('MIN', 2024, 80, 17, 2200, 1138, 480, 92, 388, 181, 58, 72, 108, 189,
        426, 923, 175, 462, 111, 143, 0.577, 0.556, 0.215, 15.8, 5.7, 1.6, 2),
    ('MIN', 2025, 77, 3, 2007, 1046, 477, 90, 387, 170, 76, 78, 126, 195,
        397, 871, 162, 448, 90, 123, 0.565, 0.549, 0.221, 15.4, 4, 0.9, 1.5);
