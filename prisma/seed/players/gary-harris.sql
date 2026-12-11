-- https://www.nba.com/stats/player/203914
-- https://www.basketball-reference.com/players/h/harriga01.html
-- https://www.salaryswish.com/players/gary-harris

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gary-harris', 203914, 'Gary Harris', 'SG', NULL,
    76, 210, '1994-09-14', 'USA', 'Michigan State', 'Michigan State',
    2014, 19, 12, '11', 3634153
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 61, 30, 1730, 679, 122, 36, 86, 108, 59, 9, 61, 112,
        240, 553, 116, 302, 83, 95, 0.571, 0.539, 0.164, 10.9, 2.2, -2.4, -0.2),
    ('ORL', 2022, 48, 42, 1184, 397, 98, 21, 77, 59, 45, 12, 28, 93,
        138, 307, 94, 218, 27, 30, 0.620, 0.603, 0.126, 10.5, 2.3, -0.7, 0.4),
    ('ORL', 2023, 54, 27, 1297, 372, 91, 24, 67, 87, 49, 14, 31, 91,
        131, 297, 76, 205, 34, 45, 0.587, 0.569, 0.117, 9.4, 2.7, -1.2, 0.3),
    ('ORL', 2024, 48, 3, 711, 145, 64, 20, 44, 30, 26, 12, 17, 45,
        51, 133, 36, 101, 7, 12, 0.524, 0.519, 0.095, 6.9, 1, -2.7, -0.1),
    ('MIL', 2025, 48, 2, 661, 128, 61, 16, 45, 51, 27, 9, 19, 53,
        46, 104, 28, 68, 8, 9, 0.593, 0.577, 0.085, 8, 0.7, -2.5, -0.1);
