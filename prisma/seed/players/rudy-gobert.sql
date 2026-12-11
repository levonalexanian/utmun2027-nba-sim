-- https://www.nba.com/stats/player/203497
-- https://www.basketball-reference.com/players/g/goberru01.html
-- https://www.salaryswish.com/players/rudy-gobert

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'rudy-gobert', 203497, 'Rudy Gobert', 'C', NULL,
    85, 258, '1992-06-26', 'France', NULL, 'Cholet Basket',
    2013, 27, 13, '27', 35000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2021, 66, 66, 2120, 1027, 968, 241, 727, 72, 45, 137, 119, 176,
        362, 508, 0, 4, 303, 439, 0.732, 0.713, 0.169, 24.7, 11.7, 4.6, 3.6),
    ('MIN', 2022, 70, 70, 2148, 939, 814, 231, 583, 87, 56, 95, 122, 210,
        360, 546, 0, 3, 219, 340, 0.675, 0.659, 0.163, 18.9, 7.8, 0.7, 1.4),
    ('MIN', 2023, 76, 76, 2593, 1061, 982, 285, 697, 102, 52, 162, 118, 238,
        406, 614, 0, 3, 249, 390, 0.675, 0.661, 0.154, 19.3, 11.6, 1.8, 2.5),
    ('MIN', 2024, 72, 72, 2388, 866, 785, 265, 520, 127, 56, 104, 89, 182,
        341, 510, 0, 0, 184, 273, 0.687, 0.669, 0.130, 18.3, 10.1, 1.9, 2.4),
    ('MIN', 2025, 76, 76, 2380, 829, 872, 299, 573, 128, 58, 124, 106, 199,
        335, 491, 0, 5, 159, 302, 0.664, 0.682, 0.129, 17.5, 8.7, 1, 1.8);
