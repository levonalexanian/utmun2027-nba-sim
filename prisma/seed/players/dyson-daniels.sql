-- https://www.nba.com/stats/player/1630700?PerMode=Totals
-- https://www.basketball-reference.com/players/d/daniedy01.html
-- https://www.salaryswish.com/players/dyson-daniels

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dyson-daniels', 1630700, 'Dyson Daniels', 'SG', 'SF',
    79, 199, '2003-03-17', 'Australia', 'NBA G League Ignite',
    2022, 8, 4, '5', 7707709
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2022, 59, 11, 1042, 227, 188, 36, 152, 134, 43, 11, 57, 99,
        87, 208, 27, 86, 26, 40, 0.503, 0.483, 0.116, 8.8, 1.3, -1.8, 0.0),
    ('NOP', 2023, 61, 16, 1359, 354, 236, 62, 174, 164, 85, 25, 59, 101,
        139, 311, 42, 135, 34, 53, 0.529, 0.514, 0.126, 12.0, 2.9, 0.6, 0.9),
    ('ATL', 2024, 76, 76, 2571, 1073, 449, 124, 325, 333, 229, 55, 155, 175,
        455, 923, 80, 235, 83, 140, 0.545, 0.536, 0.182, 15.6, 5.0, 1.5, 2.3),
    ('ATL', 2025, 76, 76, 2520, 901, 520, 184, 336, 449, 149, 31, 135, 166,
        402, 777, 22, 117, 75, 122, 0.542, 0.532, 0.160, 15.5, 6.6, 1.3, 2.1);
