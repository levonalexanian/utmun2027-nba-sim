-- https://www.basketball-reference.com/players/h/hausesa01.html
-- https://www.nba.com/stats/player/1630573
-- https://www.salaryswish.com/players/sam-hauser

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'sam-hauser', 1630573, 'Sam Hauser', 'PF', 'SF',
    79, 217, '1997-12-08', 'USA', 'Virginia', 'Virginia',
    NULL, NULL, 5, '30', 10044644
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 26, 0, 158, 65, 29, 5, 24, 10, 1, 2, 2, 7,
        23, 50, 19, 44, 0, 0, 0.650, 0.650, 0.145, 14.8, 0.6, 2.3, 0.2),
    ('BOS', 2022, 80, 8, 1290, 512, 204, 35, 169, 71, 29, 21, 30, 99,
        180, 396, 140, 335, 12, 17, 0.634, 0.631, 0.147, 12.7, 3.4, 1.0, 1.0),
    ('BOS', 2023, 79, 13, 1741, 712, 276, 45, 231, 82, 40, 25, 32, 99,
        249, 558, 197, 465, 17, 19, 0.629, 0.623, 0.150, 13.0, 4.9, 1.2, 1.4),
    ('BOS', 2024, 71, 19, 1541, 605, 224, 44, 180, 64, 41, 13, 23, 87,
        214, 474, 166, 399, 11, 11, 0.632, 0.627, 0.143, 12.8, 4.4, 0.8, 1.1),
    ('BOS', 2025, 78, 49, 1934, 719, 300, 56, 244, 114, 38, 23, 35, 113,
        252, 601, 198, 504, 17, 20, 0.590, 0.584, 0.145, 11.9, 5.0, 0.6, 1.3);
