-- https://www.nba.com/stats/player/1631095
-- https://www.basketball-reference.com/players/s/smithja05.html
-- https://www.salaryswish.com/players/jabari-smith-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jabari-smith-jr', 1631095, 'Jabari Smith Jr.', 'PF', NULL,
    83, 220, '2003-05-13', 'USA', 'Auburn', 'Auburn',
    2022, 3, 4, '10', 12350392
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2022, 79, 79, 2451, 1010, 569, 122, 447, 101, 43, 74, 104, 227,
        364, 892, 120, 391, 162, 206, 0.514, 0.475, 0.184, 11.2, 1.9, -3.7, -1.1),
    ('HOU', 2023, 76, 76, 2424, 1044, 616, 139, 477, 121, 52, 61, 89, 200,
        378, 833, 138, 380, 150, 185, 0.571, 0.537, 0.176, 13.8, 5.6, -0.4, 1),
    ('HOU', 2024, 57, 39, 1716, 698, 399, 105, 294, 60, 25, 41, 61, 123,
        248, 566, 98, 277, 104, 126, 0.562, 0.525, 0.164, 12.6, 4.2, -0.7, 0.6),
    ('HOU', 2025, 77, 77, 2705, 1215, 529, 108, 421, 143, 56, 71, 105, 192,
        438, 974, 177, 488, 162, 209, 0.570, 0.541, 0.182, 13.5, 6.6, -0.7, 0.9);
