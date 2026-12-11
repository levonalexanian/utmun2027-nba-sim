-- https://www.nba.com/stats/player/1631165
-- https://www.basketball-reference.com/players/e/elliske01.html
-- https://www.salaryswish.com/players/keon-ellis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keon-ellis', 1631165, 'Keon Ellis', 'SG', NULL,
    76, 175, '2000-01-08', 'USA', 'Alabama', 'Alabama',
    NULL, NULL, 4, '14', 2301587
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2022, 16, 0, 71, 24, 8, 4, 4, 6, 5, 1, 1, 10,
        7, 16, 6, 12, 4, 7, 0.629, 0.625, 0.121, 14, 0.2, 1.3, 0.1),
    ('SAC', 2023, 57, 21, 978, 310, 124, 32, 92, 85, 51, 29, 37, 112,
        107, 232, 70, 168, 26, 35, 0.627, 0.612, 0.124, 12, 2.3, 1.2, 0.8),
    ('SAC', 2024, 80, 28, 1948, 666, 212, 60, 152, 120, 121, 63, 71, 176,
        227, 464, 139, 321, 73, 86, 0.664, 0.639, 0.127, 13.5, 5, 1.9, 1.9),
    ('TOT', 2025, 72, 11, 1478, 480, 135, 38, 97, 72, 83, 46, 41, 134,
        169, 384, 91, 251, 51, 70, 0.579, 0.559, 0.130, 10.8, 2.2, -0.5, 0.6),
    ('SAC', 2025, 43, 5, 758, 239, 55, 15, 40, 26, 46, 22, 21, 69,
        83, 209, 53, 144, 20, 32, 0.536, 0.524, 0.137, 9.1, 0.4, -1.9, 0),
    ('CLE', 2025, 29, 6, 720, 241, 80, 23, 57, 46, 37, 24, 20, 65,
        86, 175, 38, 107, 31, 38, 0.629, 0.600, 0.124, 12.5, 1.8, 1.1, 0.6);
