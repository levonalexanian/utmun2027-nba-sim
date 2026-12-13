-- https://www.nba.com/stats/player/1627752
-- https://www.basketball-reference.com/players/p/princta02.html
-- https://www.salaryswish.com/players/taurean-prince

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'taurean-prince', 1627752, 'Taurean Prince', 'SF', 'PF',
    78, 218, '1994-03-22', 'USA', 'Baylor', 'Baylor',
    2016, 12, 10, '12', 3303774
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 69, 8, 1177, 502, 174, 26, 148, 68, 47, 23, 53, 116,
        177, 390, 86, 229, 62, 82, 0.589, 0.564, 0.170, 12.4, 2.2, -0.9, 0.3),
    ('MIN', 2022, 54, 4, 1192, 493, 132, 15, 117, 84, 28, 15, 69, 123,
        177, 379, 74, 194, 65, 77, 0.597, 0.565, 0.173, 10, 1.3, -3.3, -0.4),
    ('LAL', 2023, 78, 49, 2108, 697, 230, 21, 209, 119, 58, 35, 73, 146,
        253, 572, 141, 356, 50, 68, 0.579, 0.566, 0.138, 8.8, 1.9, -2.8, -0.4),
    ('MIL', 2024, 80, 73, 2166, 656, 287, 34, 253, 155, 76, 15, 82, 165,
        235, 514, 147, 335, 39, 48, 0.613, 0.600, 0.125, 9.8, 3.5, -1.7, 0.1),
    ('MIL', 2025, 26, 7, 611, 239, 81, 4, 77, 46, 16, 6, 31, 48,
        86, 191, 61, 140, 6, 6, 0.617, 0.610, 0.162, 10.5, 0.5, -3.1, -0.2);
