-- https://www.nba.com/stats/player/202681
-- https://www.basketball-reference.com/players/i/irvinky01.html
-- https://www.salaryswish.com/players/kyrie-irving

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyrie-irving', 202681, 'Kyrie Irving', 'SG', 'PG',
    74, 195, '1992-03-23', 'Australia', 'Duke', 'Duke',
    2011, 1, 14, '11', 36566002
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 29, 29, 1092, 796, 127, 16, 111, 167, 41, 17, 73, 81,
        289, 616, 100, 239, 118, 129, 0.592, 0.550, 0.294, 21.4, 3.3, 3, 1.4),
    ('TOT', 2022, 60, 60, 2241, 1623, 304, 59, 245, 331, 66, 45, 128, 165,
        594, 1203, 188, 496, 247, 273, 0.613, 0.572, 0.289, 22.4, 7.4, 4.1, 3.5),
    ('BKN', 2022, 40, 40, 1478, 1084, 204, 38, 166, 211, 41, 33, 91, 109,
        398, 819, 130, 348, 158, 179, 0.604, 0.565, 0.297, 21.6, 4.3, 3.8, 2.2),
    ('DAL', 2022, 20, 20, 763, 539, 100, 21, 79, 120, 25, 12, 37, 56,
        196, 384, 58, 148, 89, 94, 0.634, 0.586, 0.274, 24, 3.1, 4.9, 1.3),
    ('DAL', 2023, 58, 58, 2030, 1487, 290, 44, 246, 299, 74, 28, 106, 112,
        562, 1131, 173, 421, 190, 210, 0.608, 0.573, 0.281, 21.9, 6.9, 4.9, 3.6),
    ('DAL', 2024, 50, 50, 1804, 1234, 240, 60, 180, 231, 66, 23, 111, 101,
        447, 945, 144, 359, 196, 214, 0.594, 0.549, 0.274, 19.9, 4.6, 3.4, 2.5);
