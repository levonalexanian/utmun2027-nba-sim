-- https://www.nba.com/stats/player/1630171
-- https://www.basketball-reference.com/players/o/okorois01.html
-- https://www.salaryswish.com/players/isaac-okoro

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaac-okoro', 1630171, 'Isaac Okoro', 'SG', 'SF',
    76, 225, '2001-01-26', 'USA', 'Auburn', 'Auburn',
    2020, 5, 6, '35', 11000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 67, 61, 1981, 588, 201, 72, 129, 121, 56, 22, 58, 164,
        207, 431, 55, 157, 119, 155, 0.589, 0.544, 0.124, 10.4, 4.2, -1.7, 0.1),
    ('CLE', 2022, 76, 46, 1652, 490, 187, 52, 135, 87, 56, 30, 42, 158,
        175, 354, 62, 171, 78, 103, 0.614, 0.582, 0.119, 10.7, 4.2, -0.3, 0.7),
    ('CLE', 2023, 69, 42, 1887, 647, 206, 67, 139, 132, 57, 34, 54, 140,
        235, 480, 84, 215, 93, 137, 0.599, 0.577, 0.139, 11.4, 4.2, -1.1, 0.4),
    ('CLE', 2024, 55, 22, 1053, 337, 130, 49, 81, 68, 32, 16, 23, 104,
        124, 267, 56, 151, 33, 46, 0.587, 0.569, 0.125, 10.7, 2.5, -0.5, 0.4),
    ('CHI', 2025, 63, 62, 1695, 584, 173, 69, 104, 100, 46, 29, 46, 162,
        211, 459, 73, 221, 89, 112, 0.574, 0.539, 0.136, 9.8, 2.2, -3.8, -0.8);
