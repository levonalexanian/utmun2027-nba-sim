-- https://www.nba.com/stats/player/1631157
-- https://www.basketball-reference.com/players/r/rolliry01.html
-- https://www.salaryswish.com/players/ryan-rollins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ryan-rollins', 1631157, 'Ryan Rollins', 'PG', NULL,
    75, 180, '2002-07-03', 'USA', 'Toledo', 'Toledo',
    2022, 44, 4, '13', 4000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2022, 12, 0, 62, 23, 12, 3, 9, 6, 1, 1, 16, 10,
        7, 20, 3, 9, 6, 6, 0.508, 0.425, 0.261, -1.4, -0.3, -15, -0.2),
    ('TOT', 2023, 13, 0, 78, 44, 13, 2, 11, 14, 10, 3, 8, 8,
        14, 27, 3, 4, 13, 17, 0.638, 0.574, 0.230, 22, 0.3, 5.7, 0.2),
    ('WAS', 2023, 10, 0, 66, 41, 11, 2, 9, 11, 8, 3, 7, 7,
        13, 25, 2, 3, 13, 17, 0.631, 0.560, 0.252, 22.7, 0.2, 5, 0.1),
    ('MIL', 2023, 3, 0, 12, 3, 2, 0, 2, 3, 2, 0, 1, 1,
        1, 2, 1, 1, 0, 0, 0.750, 0.750, 0.108, 18.5, 0, 9.2, 0),
    ('MIL', 2024, 56, 19, 820, 349, 108, 21, 87, 104, 42, 17, 53, 88,
        132, 271, 49, 120, 36, 45, 0.600, 0.577, 0.184, 14, 1.7, -0.5, 0.3),
    ('MIL', 2025, 74, 67, 2376, 1281, 338, 54, 284, 414, 110, 31, 201, 193,
        486, 1030, 184, 453, 125, 157, 0.583, 0.561, 0.242, 16.2, 3.4, 0.2, 1.3);
