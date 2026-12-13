-- https://www.nba.com/stats/player/203939
-- https://www.basketball-reference.com/players/p/poweldw01.html
-- https://www.salaryswish.com/players/dwight-powell

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dwight-powell', 203939, 'Dwight Powell', 'C', NULL,
    82, 240, '1991-07-20', 'Canada', 'Stanford', 'Stanford',
    2014, 45, 12, '7', 4000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2021, 82, 71, 1798, 717, 404, 173, 231, 97, 37, 39, 64, 220,
        269, 401, 13, 37, 166, 212, 0.725, 0.687, 0.140, 18.1, 8.2, 0.9, 1.3),
    ('DAL', 2022, 76, 64, 1458, 506, 314, 149, 165, 69, 48, 26, 65, 209,
        197, 269, 0, 5, 112, 168, 0.738, 0.732, 0.126, 15.5, 5.1, -1.2, 0.3),
    ('DAL', 2023, 63, 9, 836, 208, 214, 97, 117, 84, 26, 20, 32, 113,
        72, 106, 1, 3, 63, 89, 0.716, 0.684, 0.091, 14.5, 3.1, -0.3, 0.4),
    ('DAL', 2024, 55, 3, 551, 114, 118, 47, 71, 55, 18, 21, 18, 75,
        42, 61, 2, 5, 28, 43, 0.713, 0.705, 0.076, 12.9, 1.7, 0, 0.3),
    ('DAL', 2025, 63, 12, 904, 210, 257, 96, 161, 68, 34, 21, 41, 133,
        65, 101, 2, 7, 78, 112, 0.699, 0.653, 0.089, 12.6, 2.6, -1.4, 0.1);
