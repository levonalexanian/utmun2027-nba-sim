-- https://www.nba.com/stats/player/1631105
-- https://www.basketball-reference.com/players/d/durenja01.html
-- https://www.salaryswish.com/players/jalen-duren

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-duren', 1631105, 'Jalen Duren', 'C', NULL,
    82, 250, '2003-11-18', 'USA', 'Memphis', 'Memphis',
    2022, 13, 4, '0', 6483144
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2022, 67, 31, 1670, 612, 595, 229, 366, 75, 44, 59, 92, 182,
        258, 398, 0, 2, 96, 157, 0.655, 0.648, 0.143, 17.3, 4.5, -0.8, 0.5),
    ('DET', 2023, 61, 60, 1777, 841, 709, 192, 517, 147, 33, 47, 129, 192,
        349, 564, 0, 4, 143, 181, 0.653, 0.619, 0.185, 18.7, 4.8, -0.1, 0.9),
    ('DET', 2024, 78, 78, 2034, 918, 807, 277, 530, 209, 54, 89, 136, 251,
        378, 546, 0, 0, 162, 242, 0.703, 0.692, 0.164, 21.4, 9.2, 3.1, 2.7),
    ('DET', 2025, 70, 70, 1976, 1365, 737, 265, 472, 138, 57, 59, 130, 195,
        522, 803, 0, 0, 321, 430, 0.688, 0.650, 0.236, 26.1, 11, 5, 3.5);
