-- https://www.nba.com/stats/player/1630163?PerMode=Totals
-- https://www.basketball-reference.com/players/b/ballla01.html
-- https://www.salaryswish.com/players/lamelo-ball

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'lamelo-ball', 1630163, 'LaMelo Ball', 'PG', 'SG',
    79, 180, '2001-08-22', 'USA', 'Illawarra Hawks',
    2020, 3, 6, '1', 37958760
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 75, 75, 2422, 1508, 501, 108, 393, 571, 119, 30, 245, 237,
        538, 1254, 220, 565, 212, 243, 0.554, 0.517, 0.282, 19.7, 5.8, 3.4, 3.3),
    ('CHA', 2022, 36, 36, 1268, 838, 231, 42, 189, 304, 46, 11, 129, 118,
        296, 721, 144, 383, 102, 122, 0.541, 0.510, 0.300, 17.9, 1.8, 2.4, 1.4),
    ('CHA', 2023, 22, 22, 711, 526, 113, 29, 84, 176, 40, 4, 83, 79,
        183, 423, 70, 197, 90, 104, 0.561, 0.515, 0.343, 20.8, 1.1, 3.3, 1.0),
    ('CHA', 2024, 47, 47, 1504, 1184, 232, 47, 185, 346, 54, 13, 167, 157,
        406, 1003, 179, 528, 193, 229, 0.536, 0.494, 0.359, 19.1, 2.0, 3.2, 2.0),
    ('CHA', 2025, 72, 69, 2017, 1445, 347, 65, 282, 514, 87, 17, 202, 195,
        506, 1244, 272, 740, 161, 179, 0.546, 0.516, 0.320, 19.7, 6.2, 4.7, 3.4);
