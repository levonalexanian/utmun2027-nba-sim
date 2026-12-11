-- https://www.nba.com/stats/player/1631108
-- https://www.basketball-reference.com/players/c/chrisma02.html
-- https://www.salaryswish.com/players/max-christie

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'max-christie', 1631108, 'Max Christie', 'SG', NULL,
    77, 190, '2003-02-10', 'USA', 'Michigan State', 'Michigan State',
    2022, 35, 4, '00', 7714286
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2022, 41, 3, 512, 128, 75, 7, 68, 21, 9, 7, 13, 33,
        44, 106, 26, 62, 14, 16, 0.566, 0.538, 0.104, 7.4, 0.6, -3.1, -0.1),
    ('LAL', 2023, 67, 7, 944, 284, 142, 15, 127, 60, 20, 17, 35, 57,
        103, 241, 42, 118, 36, 46, 0.544, 0.515, 0.136, 8.4, 0.7, -3.6, -0.4),
    ('TOT', 2024, 78, 36, 2127, 749, 258, 38, 220, 146, 64, 31, 88, 115,
        252, 590, 115, 314, 130, 152, 0.570, 0.525, 0.152, 10.4, 2.7, -2.5, -0.3),
    ('DAL', 2024, 32, 11, 973, 359, 135, 13, 122, 80, 29, 10, 49, 42,
        124, 302, 55, 151, 56, 65, 0.543, 0.502, 0.168, 10.2, 0.7, -3.4, -0.3),
    ('LAL', 2024, 46, 25, 1154, 390, 123, 25, 98, 66, 35, 21, 39, 73,
        128, 288, 60, 163, 74, 87, 0.598, 0.549, 0.139, 10.6, 2, -1.8, 0),
    ('DAL', 2025, 77, 68, 2244, 945, 249, 15, 234, 151, 47, 27, 96, 98,
        320, 725, 180, 446, 125, 139, 0.601, 0.566, 0.165, 11, 2.7, -1.5, 0.3);
