-- https://www.nba.com/stats/player/1630703
-- https://www.basketball-reference.com/players/h/hendesc01.html
-- https://www.salaryswish.com/players/scoot-henderson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'scoot-henderson', 1630703, 'Scoot Henderson', 'PG', NULL,
    75, 207, '2004-02-03', 'USA', 'NBA G League Ignite',
    2023, 3, 3, '00', 10748040
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2023, 62, 32, 1765, 868, 194, 53, 141, 336, 48, 13, 212, 195,
        307, 797, 87, 268, 167, 204, 0.489, 0.440, 0.265, 9.5, -1.7, -5.8, -1.7),
    ('POR', 2024, 66, 10, 1759, 837, 198, 52, 146, 335, 68, 13, 177, 181,
        287, 685, 105, 297, 158, 206, 0.540, 0.496, 0.225, 12.5, 1.8, -2.2, -0.1),
    ('POR', 2025, 30, 10, 748, 427, 80, 18, 62, 112, 27, 9, 73, 85,
        143, 342, 57, 162, 84, 100, 0.553, 0.501, 0.250, 12.9, 1.0, -2.2, 0.0);
