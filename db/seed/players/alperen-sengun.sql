-- https://www.nba.com/stats/player/1630578
-- https://www.basketball-reference.com/players/s/sengual01.html
-- https://www.salaryswish.com/players/alperen-sengun

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'alperen-sengun', 1630578, 'Alperen Şengün', 'C', NULL,
    83, 243, '2002-07-25', 'Turkey', 'Beşiktaş',
    2021, 16, 5, '28', 33944954
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 72, 13, 1489, 692, 393, 138, 255, 185, 59, 68, 145, 214,
        249, 525, 29, 117, 165, 232, 0.552, 0.502, 0.220, 16, 2.1, -1, 0.4),
    ('HOU', 2022, 75, 72, 2171, 1109, 678, 242, 436, 291, 70, 70, 193, 258,
        442, 799, 19, 57, 206, 288, 0.599, 0.565, 0.214, 19.7, 5.2, 1.4, 1.9),
    ('HOU', 2023, 63, 63, 2046, 1331, 589, 183, 406, 312, 76, 46, 162, 211,
        527, 982, 33, 111, 244, 352, 0.585, 0.553, 0.270, 22, 6.9, 4.9, 3.5),
    ('HOU', 2024, 76, 76, 2395, 1451, 786, 262, 524, 372, 84, 61, 194, 209,
        567, 1143, 21, 90, 296, 428, 0.545, 0.505, 0.262, 21.4, 8.3, 4.4, 3.9),
    ('HOU', 2025, 72, 72, 2398, 1466, 640, 215, 425, 445, 85, 77, 227, 238,
        583, 1123, 40, 131, 260, 376, 0.569, 0.537, 0.266, 21.4, 8, 4.2, 3.7);
