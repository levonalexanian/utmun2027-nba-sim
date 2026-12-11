-- https://www.nba.com/stats/player/1630224
-- https://www.basketball-reference.com/players/g/greenja05.html
-- https://www.salaryswish.com/players/jalen-green
-- https://fanspo.com/nba/players/jalen-green/1630224/contract

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-green', 1630224, 'Jalen Green', 'SG', NULL,
    76, 186, '2002-02-09', 'USA', 'NBA G League Ignite',
    2021, 2, 5, '4', 33333333
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 67, 67, 2138, 1157, 226, 33, 193, 176, 44, 18, 135, 103,
        406, 954, 157, 458, 188, 236, 0.547, 0.508, 0.237, 12.5, 0.7, -2.9, -0.5),
    ('HOU', 2022, 76, 76, 2602, 1683, 284, 43, 241, 281, 59, 18, 200, 131,
        566, 1359, 187, 554, 364, 463, 0.538, 0.485, 0.281, 14.5, 1.8, -2.1, 0),
    ('HOU', 2023, 82, 82, 2601, 1610, 423, 41, 382, 291, 66, 28, 191, 115,
        563, 1332, 201, 605, 283, 352, 0.541, 0.498, 0.274, 14.7, 3.1, -0.5, 1),
    ('HOU', 2024, 82, 82, 2697, 1723, 377, 45, 332, 282, 71, 27, 203, 127,
        608, 1437, 234, 661, 273, 336, 0.544, 0.505, 0.273, 15.1, 5.1, 0.5, 1.7),
    ('PHX', 2025, 32, 27, 828, 568, 116, 16, 100, 91, 34, 8, 72, 42,
        216, 512, 71, 227, 65, 87, 0.516, 0.491, 0.319, 14.8, 0.3, -1.1, 0.2);
