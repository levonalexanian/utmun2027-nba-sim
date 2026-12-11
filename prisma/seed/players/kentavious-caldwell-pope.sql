-- https://www.nba.com/stats/player/203484
-- https://www.basketball-reference.com/players/c/caldwke01.html
-- https://www.salaryswish.com/players/kentavious-caldwellpope

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kentavious-caldwell-pope', 203484, 'Kentavious Caldwell-Pope', 'SG', NULL,
    77, 204, '1993-02-18', 'USA', 'Georgia', 'Georgia',
    2013, 8, 13, '3', 21621500
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 77, 77, 2329, 1018, 261, 41, 220, 145, 83, 26, 97, 139,
        361, 829, 159, 408, 137, 154, 0.568, 0.531, 0.190, 12.6, 2.8, -1.5, 0.3),
    ('DEN', 2022, 76, 76, 2381, 822, 208, 35, 173, 183, 112, 35, 86, 145,
        292, 632, 135, 319, 103, 125, 0.598, 0.569, 0.141, 11.5, 4.5, -1, 0.6),
    ('DEN', 2023, 76, 76, 2402, 766, 183, 31, 152, 183, 98, 42, 75, 151,
        270, 587, 125, 308, 101, 113, 0.602, 0.566, 0.129, 10.7, 4.8, -1.4, 0.4),
    ('ORL', 2024, 77, 77, 2279, 673, 169, 33, 136, 136, 99, 34, 62, 136,
        239, 544, 113, 330, 82, 95, 0.574, 0.543, 0.124, 9.9, 4.6, -1.4, 0.3),
    ('MEM', 2025, 51, 14, 1088, 428, 125, 20, 105, 139, 43, 8, 61, 57,
        150, 366, 55, 174, 73, 80, 0.533, 0.485, 0.177, 11, 0.7, -2.5, -0.1);
