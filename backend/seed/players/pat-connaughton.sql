-- https://www.nba.com/stats/player/1626192?PerMode=Totals
-- https://www.basketball-reference.com/players/c/connapa01.html
-- https://www.salaryswish.com/players/pat-connaughton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pat-connaughton', 1626192, 'Pat Connaughton', 'SG', 'SF',
    77, 209, '1993-01-06', 'USA', 'Notre Dame', 'Notre Dame',
    2015, 41, 11, '21', 10739683
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 65, 19, 1691, 645, 273, 45, 228, 82, 59, 15, 35, 86,
        227, 496, 146, 370, 45, 54, 0.620, 0.605, 0.140, 13.4, 4.4, 1.2, 1.4),
    ('MIL', 2022, 61, 33, 1443, 466, 283, 50, 233, 77, 37, 11, 33, 69,
        165, 421, 109, 322, 27, 41, 0.531, 0.521, 0.138, 10.0, 2.5, -1.0, 0.3),
    ('MIL', 2023, 76, 3, 1676, 428, 239, 51, 188, 161, 40, 19, 49, 99,
        151, 347, 82, 238, 44, 58, 0.574, 0.553, 0.109, 9.6, 2.8, -1.6, 0.2),
    ('MIL', 2024, 41, 1, 603, 216, 109, 19, 90, 70, 9, 11, 24, 45,
        83, 177, 26, 81, 24, 31, 0.567, 0.542, 0.156, 12.1, 1.2, -2.3, 0.0),
    ('CHA', 2025, 42, 0, 297, 110, 61, 15, 46, 18, 11, 1, 11, 9,
        38, 85, 21, 52, 13, 20, 0.586, 0.571, 0.149, 12.9, 0.7, 0.1, 0.2);
