-- https://www.nba.com/stats/player/1641824
-- https://www.basketball-reference.com/players/b/buzelma01.html
-- https://www.salaryswish.com/players/matas-buzelis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'matas-buzelis', 1641824, 'Matas Buzelis', 'PF', 'SF',
    80, 196, '2004-10-13', 'USA', NULL, 'NBA G League Ignite',
    2024, 11, 2, '14', 5455560
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2024, 80, 31, 1511, 688, 278, 55, 223, 79, 29, 75, 74, 128,
        252, 555, 96, 266, 88, 108, 0.571, 0.541, 0.187, 12.5, 1.9, -2.5, -0.2),
    ('CHI', 2025, 77, 77, 2248, 1252, 448, 77, 371, 158, 55, 116, 159, 177,
        446, 963, 173, 495, 187, 238, 0.586, 0.553, 0.228, 14.8, 2.6, -1, 0.5);
