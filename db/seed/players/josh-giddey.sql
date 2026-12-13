-- https://www.nba.com/stats/player/1630581
-- https://www.basketball-reference.com/players/g/giddejo01.html
-- https://www.salaryswish.com/players/josh-giddey
-- https://www.nba.com/gamenotes/bulls.pdf?tid=1732254249398

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'josh-giddey', 1630581, 'Josh Giddey', 'PG', 'SG',
    79, 214, '2002-10-10', 'Australia', NULL, 'Adelaide 36ers',
    2021, 6, 5, '3', 25000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 54, 54, 1700, 674, 421, 98, 323, 345, 51, 20, 171, 88,
        281, 670, 56, 213, 56, 79, 0.478, 0.461, 0.222, 13.3, 0.4, -0.9, 0.5),
    ('OKC', 2022, 76, 76, 2367, 1260, 599, 148, 451, 469, 57, 31, 211, 143,
        539, 1118, 76, 234, 106, 145, 0.533, 0.516, 0.246, 17.1, 4, 1.2, 1.9),
    ('OKC', 2023, 80, 80, 2011, 986, 514, 111, 403, 386, 51, 44, 168, 111,
        402, 847, 82, 243, 100, 124, 0.547, 0.523, 0.231, 16.6, 4.3, 1.5, 1.8),
    ('CHI', 2024, 70, 69, 2117, 1022, 566, 127, 439, 503, 84, 45, 202, 122,
        371, 798, 105, 278, 175, 224, 0.570, 0.531, 0.217, 18.1, 5.3, 3, 2.7),
    ('CHI', 2025, 54, 51, 1731, 919, 448, 67, 381, 494, 55, 27, 196, 90,
        321, 717, 103, 283, 174, 228, 0.562, 0.520, 0.244, 18, 3.2, 2.7, 2);
