-- https://www.nba.com/stats/player/203501
-- https://www.basketball-reference.com/players/h/hardati02.html
-- https://www.salaryswish.com/players/tim-hardawayjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tim-hardaway-jr', 203501, 'Tim Hardaway Jr.', 'SG', 'SF',
    77, 205, '1992-03-16', 'USA', 'Michigan', 'Michigan',
    2013, 24, 13, '10', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 42, 20, 1245, 598, 156, 13, 143, 92, 38, 6, 34, 74,
        209, 530, 102, 304, 78, 103, 0.520, 0.491, 0.220, 12.7, 2.0, -0.2, 0.6),
    ('DAL', 2022, 71, 45, 2152, 1019, 251, 21, 230, 129, 49, 12, 60, 120,
        340, 847, 212, 550, 127, 165, 0.554, 0.527, 0.206, 12.1, 2.3, -1.8, 0.1),
    ('DAL', 2023, 79, 12, 2120, 1139, 254, 22, 232, 139, 42, 6, 69, 106,
        392, 976, 211, 597, 144, 169, 0.542, 0.510, 0.226, 12.1, 2.2, -2.9, -0.5),
    ('DET', 2024, 77, 77, 2153, 844, 183, 18, 165, 123, 38, 7, 48, 96,
        276, 680, 168, 457, 124, 145, 0.567, 0.529, 0.155, 9.8, 3.5, -2.1, 0.0),
    ('DEN', 2025, 80, 6, 2127, 1079, 206, 17, 189, 108, 42, 10, 43, 100,
        348, 779, 224, 550, 159, 196, 0.624, 0.591, 0.185, 13.5, 4.4, -0.7, 0.7);
