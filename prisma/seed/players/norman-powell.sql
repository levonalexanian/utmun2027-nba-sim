-- https://www.nba.com/stats/player/1626181?PerMode=Totals
-- https://www.basketball-reference.com/players/p/powelno01.html
-- https://www.salaryswish.com/players/norman-powell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'norman-powell', 1626181, 'Norman Powell', 'SG', NULL,
    75, 215, '1993-05-25', 'USA', 'UCLA', 'UCLA',
    2015, 46, 11, '24', 20482758
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 45, 41, 1458, 853, 145, 20, 125, 96, 42, 21, 69, 106,
        279, 605, 106, 253, 189, 233, 0.603, 0.549, 0.231, 16.3, 2.8, -0.3, 0.6),
    ('POR', 2021, 40, 39, 1333, 746, 131, 17, 114, 82, 40, 17, 62, 92,
        247, 542, 93, 229, 159, 198, 0.593, 0.542, 0.225, 15.3, 2.1, -1.0, 0.3),
    ('LAC', 2021, 5, 2, 125, 107, 14, 3, 11, 14, 2, 4, 7, 14,
        32, 63, 13, 24, 30, 35, 0.682, 0.611, 0.300, 27.1, 0.7, 7.7, 0.3),
    ('LAC', 2022, 60, 8, 1567, 1019, 175, 24, 151, 109, 50, 18, 101, 125,
        340, 710, 114, 287, 225, 277, 0.612, 0.559, 0.260, 17.1, 3.5, 0.3, 0.9),
    ('LAC', 2023, 76, 3, 1990, 1056, 195, 16, 179, 82, 43, 22, 66, 137,
        373, 768, 167, 384, 143, 172, 0.626, 0.594, 0.200, 13.9, 4.1, -0.8, 0.6),
    ('LAC', 2024, 60, 60, 1958, 1306, 190, 21, 169, 125, 73, 9, 108, 114,
        457, 945, 179, 428, 213, 265, 0.615, 0.578, 0.261, 17.5, 5.3, 1.5, 1.8),
    ('MIA', 2025, 58, 52, 1717, 1261, 203, 22, 181, 143, 64, 14, 111, 127,
        421, 895, 156, 410, 263, 318, 0.609, 0.558, 0.272, 17.5, 4.0, 1.6, 1.5);
