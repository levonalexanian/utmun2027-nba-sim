-- https://www.nba.com/stats/player/1641729
-- https://www.basketball-reference.com/players/s/sensabr01.html
-- https://www.salaryswish.com/players/brice-sensabaugh

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brice-sensabaugh', 1641729, 'Brice Sensabaugh', 'SF', NULL,
    78, 235, '2003-10-30', 'USA', 'Ohio State', 'Ohio State',
    2023, 28, 3, '28', 2693760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2023, 32, 11, 584, 241, 102, 16, 86, 55, 13, 6, 47, 43,
        85, 218, 34, 115, 37, 41, 0.511, 0.468, 0.203, 8.6, -0.3, -5.5, -0.5),
    ('UTA', 2024, 71, 15, 1432, 772, 210, 42, 168, 110, 46, 8, 107, 111,
        275, 599, 157, 372, 65, 73, 0.612, 0.590, 0.215, 13.4, 1.2, -1.2, 0.3),
    ('UTA', 2025, 75, 22, 1762, 1116, 231, 56, 175, 143, 54, 12, 124, 143,
        394, 857, 162, 442, 166, 201, 0.590, 0.554, 0.249, 14.4, 1.1, -2.6, -0.3);
