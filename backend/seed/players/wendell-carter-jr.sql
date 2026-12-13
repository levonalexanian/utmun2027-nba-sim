-- https://www.nba.com/stats/player/1628976?PerMode=Totals
-- https://www.basketball-reference.com/players/c/cartewe01.html
-- https://www.salaryswish.com/players/wendell-carterjr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'wendell-carter-jr', 1628976, 'Wendell Carter Jr.', 'C', NULL,
    82, 270, '1999-04-16', 'USA', 'Duke', 'Duke',
    2018, 7, 8, '34', 10850000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 62, 61, 1852, 931, 648, 139, 509, 171, 36, 43, 117, 169,
        359, 684, 70, 214, 143, 207, 0.601, 0.576, 0.209, 18.4, 5.0, 1.6, 1.7),
    ('ORL', 2022, 57, 54, 1690, 868, 497, 120, 377, 132, 30, 33, 106, 159,
        322, 613, 80, 225, 144, 195, 0.621, 0.591, 0.205, 17.3, 4.6, 1.0, 1.3),
    ('ORL', 2023, 55, 48, 1406, 603, 381, 112, 269, 95, 35, 28, 68, 121,
        223, 425, 64, 171, 93, 134, 0.623, 0.600, 0.172, 15.9, 4.4, 0.9, 1.0),
    ('ORL', 2024, 68, 51, 1758, 618, 492, 151, 341, 134, 52, 41, 77, 199,
        226, 491, 37, 158, 129, 175, 0.544, 0.498, 0.160, 13.7, 4.6, -1.2, 0.3),
    ('ORL', 2025, 78, 78, 2288, 922, 577, 162, 415, 154, 60, 49, 100, 267,
        326, 637, 72, 226, 198, 250, 0.617, 0.568, 0.156, 14.1, 6.2, -0.6, 0.8);
