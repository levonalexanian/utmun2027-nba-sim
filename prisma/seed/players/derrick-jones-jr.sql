-- https://www.nba.com/stats/player/1627884
-- https://www.basketball-reference.com/players/j/jonesde02.html
-- https://www.salaryswish.com/players/derrick-jonesjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'derrick-jones-jr', 1627884, 'Derrick Jones Jr.', 'SF', 'PF',
    78, 210, '1997-02-15', 'USA', 'UNLV', 'UNLV',
    NULL, NULL, 10, '5', 10000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 51, 8, 899, 286, 169, 60, 109, 30, 25, 33, 30, 105,
        105, 195, 20, 61, 56, 70, 0.633, 0.590, 0.125, 13, 2.2, -0.9, 0.2),
    ('CHI', 2022, 64, 0, 893, 319, 153, 60, 93, 34, 29, 37, 25, 86,
        115, 230, 27, 80, 62, 84, 0.597, 0.559, 0.145, 13.8, 2.4, -0.4, 0.3),
    ('DAL', 2023, 76, 66, 1783, 657, 250, 82, 168, 75, 53, 51, 65, 121,
        239, 495, 82, 239, 97, 136, 0.592, 0.566, 0.149, 11.7, 3.1, -1.5, 0.2),
    ('LAC', 2024, 77, 55, 1873, 781, 263, 93, 170, 60, 79, 33, 66, 153,
        310, 589, 78, 219, 83, 118, 0.609, 0.593, 0.165, 13.5, 4.7, -0.3, 0.8),
    ('LAC', 2025, 50, 45, 1350, 504, 173, 61, 112, 69, 45, 50, 40, 104,
        189, 379, 55, 153, 71, 93, 0.600, 0.571, 0.151, 13.3, 2.8, -0.7, 0.5);
