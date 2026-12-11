-- https://www.nba.com/stats/player/203076?PerMode=Totals
-- https://www.basketball-reference.com/players/d/davisan02.html
-- https://www.salaryswish.com/players/anthony-davis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'anthony-davis', 203076, 'Anthony Davis', 'PF', 'C',
    82, 253, '1993-03-11', 'USA', 'Kentucky', 'Kentucky',
    2012, 1, 14, '23', 54126450
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 40, 40, 1404, 927, 394, 106, 288, 122, 49, 90, 82, 97,
        370, 695, 13, 70, 174, 244, 0.578, 0.542, 0.271, 23.9, 4.5, 3.8, 2.0),
    ('LAL', 2022, 56, 54, 1905, 1451, 702, 195, 507, 148, 59, 114, 122, 146,
        542, 962, 19, 74, 348, 444, 0.627, 0.573, 0.284, 27.8, 9.0, 6.3, 4.0),
    ('LAL', 2023, 76, 76, 2700, 1876, 961, 239, 722, 266, 91, 178, 159, 177,
        713, 1283, 29, 107, 421, 516, 0.621, 0.567, 0.267, 25.8, 11.8, 5.1, 4.9),
    ('TOT', 2024, 51, 51, 1705, 1261, 590, 134, 456, 181, 59, 110, 113, 98,
        470, 910, 35, 124, 286, 369, 0.588, 0.536, 0.304, 26.3, 6.7, 5.4, 3.2),
    ('LAL', 2024, 42, 42, 1439, 1081, 499, 119, 380, 141, 54, 90, 93, 82,
        400, 758, 28, 94, 253, 321, 0.601, 0.546, 0.302, 27.1, 6.2, 6.0, 2.9),
    ('DAL', 2024, 9, 9, 266, 180, 91, 15, 76, 40, 5, 20, 20, 16,
        70, 152, 7, 30, 33, 48, 0.520, 0.484, 0.312, 21.7, 0.5, 2.5, 0.3),
    ('DAL', 2025, 20, 20, 626, 407, 221, 62, 159, 56, 22, 33, 41, 42,
        169, 334, 10, 37, 59, 81, 0.551, 0.521, 0.275, 21.5, 1.3, 2.4, 0.7);
